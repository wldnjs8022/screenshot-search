import AppKit
import Observation
import ServiceManagement
import ShotCore
import SwiftUI

@Observable @MainActor final class SettingsModel {
    private(set) var folders: [Folder] = []
    /// 폴더마다 있는 스크린샷과 모든 이미지의 수.
    private(set) var contents: [Folder.ID: (screenshots: Int, images: Int)] = [:]
    var status = Indexer.Status()
    private(set) var shortcut: Shortcut
    private(set) var shortcutFailed = false
    private(set) var opensAtLogin = SMAppService.mainApp.status == .enabled
    private(set) var problem: String?
    var isConfirmingDeletion = false

    @ObservationIgnored private let library: Library
    @ObservationIgnored private let indexer: Indexer
    @ObservationIgnored private let toggle: () -> Void
    @ObservationIgnored private var hotKey: HotKey?

    init(library: Library, indexer: Indexer, toggle: @escaping () -> Void) {
        self.library = library
        self.indexer = indexer
        self.toggle = toggle
        shortcut = UserDefaults.standard.string(forKey: "shortcut").flatMap(Shortcut.init) ?? .controlShiftCommand2
        listen()
    }

    func load() async { await change {} }

    // MARK: 폴더

    /// `old`를 주면 그 폴더의 자리를 바꾼다. 옮기거나 이름을 바꾼 폴더를 다시 고를 때다.
    func chooseFolder(replacing old: Folder? = nil) {
        let panel = NSOpenPanel()
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.directoryURL = Self.screenshotLocation
        panel.message = "스크린샷이 저장되는 폴더를 고르세요. 고른 폴더만 읽습니다."
        panel.prompt = "이 폴더 읽기"
        NSApp.activate()
        guard panel.runModal() == .OK, let url = panel.url else { return }
        Task { await use(url, replacing: old) }
    }

    func use(_ url: URL, replacing old: Folder? = nil) async {
        await change { if let old { try await self.library.moveFolder(old.id, to: url) } else { try await self.add(url) } }
    }

    /// 스크린샷만 넣는다. 스크린샷으로 보이는 것이 하나도 없는 폴더면, 다른 방법으로 모은 것으로 보고 모두 넣는다.
    private func add(_ url: URL) async throws {
        // 이미 있는 폴더면 골라 둔 것을 그대로 둔다. 바꾸면 스크린샷이 아닌 이미지에서 읽은 글자가 모두 지워진다.
        if try await library.folder(at: url) != nil { return }
        let count = try await indexer.count(in: url.path(percentEncoded: false))
        try await library.addFolder(url, includingEveryImage: count.screenshots == 0 && count.images > 0)
    }

    /// macOS가 스크린샷을 저장하는 곳. 바꾼 적이 없으면 데스크탑이다.
    private static var screenshotLocation: URL {
        UserDefaults(suiteName: "com.apple.screencapture")?.string(forKey: "location")
            .map { URL(filePath: ($0 as NSString).expandingTildeInPath, directoryHint: .isDirectory) } ?? .desktopDirectory
    }

    func remove(_ folder: Folder) { Task { await change { try await self.library.removeFolder(folder.id) } } }

    func include(everyImage: Bool, in folder: Folder) {
        Task { await change { try await self.library.addFolder(folder.url, includingEveryImage: everyImage) } }
    }

    func deleteEverything() { Task { await change { try await self.library.deleteEverything() } } }

    private func change(_ body: () async throws -> Void) async {
        problem = nil
        do { try await body() } catch let error as CocoaError where error.code == .fileReadNoPermission {
            problem = "이 폴더를 열 권한이 없습니다. 시스템 설정 > 개인정보 보호 및 보안 > 파일 및 폴더에서 허용해 주세요."
        } catch { problem = "바꾸지 못했습니다. \(error.localizedDescription)" }
        // 중간에 실패했어도 이미 바뀐 것은 화면에 맞춘다.
        do {
            folders = try await library.folders()
            try await indexer.watch()
        } catch {
            problem = "폴더 목록을 읽지 못했습니다. \(error.localizedDescription)"
        }
        await count()
    }

    /// 설정 창을 열 때마다 부른다. 그동안 찍은 이미지와, 시스템 설정에서 바꾼 로그인 항목을 반영한다.
    func refresh() async {
        opensAtLogin = SMAppService.mainApp.status == .enabled
        await count()
    }

    private func count() async { for folder in folders { contents[folder.id] = try? await indexer.count(in: folder.path) } }

    // MARK: 단축키와 로그인

    func use(_ shortcut: Shortcut) {
        self.shortcut = shortcut
        UserDefaults.standard.set(shortcut.rawValue, forKey: "shortcut")
        listen()
    }

    private func listen() {
        hotKey = nil
        hotKey = HotKey(shortcut, action: toggle)
        shortcutFailed = hotKey == nil && shortcut != .none
    }

    func open(atLogin: Bool) {
        problem = nil
        do { if atLogin { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() } } catch {
            // 시스템 설정에서 이미 바꾼 것이면 오류가 나도 뜻대로 된 것이다.
            if (SMAppService.mainApp.status == .enabled) != atLogin { problem = "로그인 설정을 바꾸지 못했습니다. \(error.localizedDescription)" }
        }
        // 시스템 설정에서 꺼 둔 적이 있으면 거기서만 다시 켤 수 있다.
        if atLogin, SMAppService.mainApp.status == .requiresApproval {
            problem = "시스템 설정 > 일반 > 로그인 항목에서 허용해 주세요."
            SMAppService.openSystemSettingsLoginItems()
        }
        opensAtLogin = SMAppService.mainApp.status == .enabled
    }
}

struct SettingsView: View {
    @Bindable var model: SettingsModel

    var body: some View {
        Form {
            Section {
                ForEach(model.folders) { FolderRow(folder: $0, model: model) }
                if model.folders.isEmpty {
                    Button("스크린샷 폴더 고르기…") { model.chooseFolder() }.buttonStyle(.borderedProminent)
                } else {
                    Button("폴더 추가…") { model.chooseFolder() }
                }
            } header: {
                Text("폴더")
            } footer: {
                Text("""
                    고른 폴더의 스크린샷에서 글자를 읽어 둡니다. 하위 폴더는 보지 않습니다. 이 맥 안에서만 처리하고 네트워크를 쓰지 않으며, 스크린샷 파일은 고치거나 지우지 않습니다.
                    새로 찍은 것은 화면 모서리의 미리보기가 사라져야 저장되고, 그 뒤에 검색됩니다.
                    """)
            }
            Section {
                Picker("검색창 열기", selection: Binding { model.shortcut } set: { model.use($0) }) {
                    ForEach(Shortcut.allCases) { Text($0.label ?? "없음").tag($0) }
                }
                if model.shortcutFailed { Text("이 단축키를 등록하지 못했습니다. 다른 것을 골라 주세요.").foregroundStyle(.red) }
                Toggle("로그인할 때 열기", isOn: Binding { model.opensAtLogin } set: { model.open(atLogin: $0) })
            } footer: {
                if model.shortcut == .shiftCommand2 { Text("Shottr, TextSniper, Xcode도 ⇧⌘2를 씁니다. 함께 쓰면 둘 다 반응할 수 있습니다.") }
            }
            if model.status.counts.total > 0 {
                Section("읽은 글자") {
                    LabeledContent("읽음", value: "\(model.status.counts.read.formatted())장")
                    if model.status.counts.waiting > 0 { LabeledContent("남음", value: "\(model.status.counts.waiting.formatted())장") }
                    if model.status.counts.failed > 0 { LabeledContent("읽지 못함", value: "\(model.status.counts.failed.formatted())장") }
                    if model.status.counts.onlyInCloud > 0 { LabeledContent("iCloud에만 있어서 읽지 않음", value: "\(model.status.counts.onlyInCloud.formatted())장") }
                    Button("모두 지우기…", role: .destructive) { model.isConfirmingDeletion = true }
                }
            }
            if let problem = model.problem { Section { Text(problem).foregroundStyle(.red) } }
        }
        .formStyle(.grouped)
        .frame(width: 520)
        .fixedSize(horizontal: false, vertical: true)
        .confirmationDialog("읽은 글자와 폴더 설정을 모두 지울까요?", isPresented: $model.isConfirmingDeletion) {
            Button("모두 지우기", role: .destructive, action: model.deleteEverything)
        } message: {
            Text("스크린샷 파일은 지우지 않습니다.")
        }
    }
}

private struct FolderRow: View {
    let folder: Folder
    let model: SettingsModel

    var body: some View {
        let contents = model.contents[folder.id]
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text((folder.path as NSString).abbreviatingWithTildeInPath).lineLimit(1).truncationMode(.middle)
                Spacer()
                Button("빼기") { model.remove(folder) }
            }
            if model.status.unreachable.contains(folder.id) {
                HStack {
                    Text("열 수 없습니다. 전에 읽은 글자는 그대로 있습니다.").foregroundStyle(.red)
                    Button("다시 고르기…") { model.chooseFolder(replacing: folder) }
                }
            } else {
                Picker("찾을 이미지", selection: Binding { folder.includesEveryImage } set: { model.include(everyImage: $0, in: folder) }) {
                    Text("스크린샷만" + count(contents?.screenshots)).tag(false)
                    Text("모든 이미지" + count(contents?.images)).tag(true)
                }
                .pickerStyle(.radioGroup)
                .horizontalRadioGroupLayout()
                .labelsHidden()
            }
        }
    }

    private func count(_ number: Int?) -> String { number.map { " \($0.formatted())장" } ?? "" }
}
