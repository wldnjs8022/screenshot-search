import ShotCore
import SwiftUI

// @State를 쓰지 않는다. macOS 27 SDK에서는 매크로가 되어 Xcode 없이는 빌드되지 않는다. 상태는 모두 SearchModel에 있다.
struct SearchView: View {
    @Bindable var model: SearchModel

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 12) {
                Image(systemName: "text.magnifyingglass").font(.system(size: 20)).foregroundStyle(.secondary).accessibilityHidden(true)
                SearchField(text: $model.query, move: model.move(by:), submit: model.submit, cancel: model.clearOrClose)
            }
            .padding(.horizontal, 20)
            .frame(height: 60)
            Divider()
            HStack(spacing: 0) {
                ResultList(model: model).frame(width: 380)
                Divider()
                PreviewPane(model: model)
            }
            .background { StillArea() }
            Divider()
            Footer(model: model)
        }
        .background(.regularMaterial)
        .ignoresSafeArea()
    }
}

/// 창은 바탕을 끌어서 옮길 수 있다. 결과와 미리보기에서는 창 대신 이미지를 끌 수 있게 그것을 막는다.
private struct StillArea: NSViewRepresentable {
    final class Still: NSView { override var mouseDownCanMoveWindow: Bool { false } }
    func makeNSView(context: Context) -> Still { Still() }
    func updateNSView(_ view: Still, context: Context) {}
}

private struct ResultList: View {
    let model: SearchModel

    var body: some View {
        VStack(spacing: 0) {
            if let notice = model.notice {
                Text(notice)
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 20)
                    .padding(.top, 12)
                    .padding(.bottom, 2)
            }
            if model.results.isEmpty {
                NothingFound(model: model)
            } else {
                ScrollViewReader { scroll in
                    ScrollView {
                        LazyVStack(spacing: 2) { rows }.padding(8)
                    }
                    .onAppear { if let id = model.selection { scroll.scrollTo(id) } }
                    // 남아 있는 줄은 다시 그리지 않는다. 창을 닫으며 버린 그림도, 하루가 지난 "오늘"도 그대로 남고, 새 검색어의 결과가 중간부터 보인다.
                    .id(model.round)
                    .onChange(of: model.selection) { _, id in if let id { scroll.scrollTo(id) } }
                }
            }
        }
        .frame(maxHeight: .infinity, alignment: .top)
    }

    @ViewBuilder private var rows: some View {
        let headings = model.showsRecent ? TakenDate.headings(of: model.results) : [:]
        ForEach(model.results) { result in
            if let heading = headings[result.id] {
                Text(heading)
                    .font(.callout.weight(.semibold)).foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(EdgeInsets(top: 8, leading: 8, bottom: 2, trailing: 8))
                    .accessibilityAddTraits(.isHeader)
            }
            ResultRow(result: result, isSelected: result.id == model.selection, images: model.images)
                .onTapGesture { model.choose(result.id) }
                .simultaneousGesture(TapGesture(count: 2).onEnded { model.choose(result.id); model.openSelected() })
                .onDrag { NSItemProvider(contentsOf: result.shot.url) ?? NSItemProvider() }
                .accessibilityAction { model.choose(result.id); model.openSelected() }
                .onAppear { if result.id == model.results.last?.id { model.showMore() } }
        }
    }
}

private struct ResultRow: View {
    let result: SearchResult
    let isSelected: Bool
    let images: ImageStore

    var body: some View {
        HStack(spacing: 12) {
            Group {
                if let image = images.thumbnails[result.id] {
                    Image(decorative: image, scale: 2).resizable().scaledToFill()
                } else {
                    Rectangle().fill(.quaternary)
                }
            }
            .frame(width: 84, height: 56)
            .clipShape(.rect(cornerRadius: 5))
            .overlay { RoundedRectangle(cornerRadius: 5).strokeBorder(.separator) }
            VStack(alignment: .leading, spacing: 4) {
                Text(Excerpt.text(of: result)).lineLimit(2)
                Text(TakenDate.text(result.shot.taken)).font(.caption).foregroundStyle(.secondary)
            }
            Spacer(minLength: 0)
        }
        .padding(8)
        .background(isSelected ? AnyShapeStyle(.tint.opacity(0.22)) : AnyShapeStyle(.clear), in: .rect(cornerRadius: 10))
        .contentShape(.rect)
        .task(id: result.id) { await images.thumbnail(for: result.shot) }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
    }
}

private struct PreviewPane: View {
    let model: SearchModel

    var body: some View {
        VStack(spacing: 12) {
            if let result = model.selected {
                let preview = model.images.preview.flatMap { $0.shot == result.id ? $0.image : nil }
                Group {
                    // 큰 그림이 올 때까지 작은 그림을 늘려서 보여준다.
                    if let image = preview ?? model.images.thumbnails[result.id] {
                        Image(decorative: image, scale: 1).resizable().interpolation(.high).scaledToFit()
                            .overlay { Marks(result: result, model: model) }
                            .clipShape(.rect(cornerRadius: 6))
                            .shadow(color: .black.opacity(0.25), radius: 6, y: 2)
                    } else {
                        Color.clear
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                Text(result.shot.url.lastPathComponent)
                    .font(.caption).foregroundStyle(.secondary).lineLimit(1).truncationMode(.middle)
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .accessibilityHidden(true)
    }
}

/// 맞은 줄을 미리보기 위에 표시한다. 줄을 누르면 그 줄만 복사한다.
private struct Marks: View {
    let result: SearchResult
    let model: SearchModel

    var body: some View {
        GeometryReader { place in
            let scale = place.size.width / Double(max(result.shot.width, 1))
            ForEach(Set(result.highlights.map(\.line)).sorted(), id: \.self) { mark($0, scale, .yellow, .orange) }
            if let line = model.pointedLine { mark(line, scale, .accentColor, .accentColor) }
            Color.clear
                .contentShape(.rect)
                .onContinuousHover { phase in
                    if case .active(let point) = phase { model.pointer(at: pixel(point, scale)) } else { model.pointer(at: nil) }
                }
                .gesture(SpatialTapGesture().onEnded { model.copyLine(at: pixel($0.location, scale)) })
        }
        .help("줄을 누르면 그 줄만 복사합니다")
    }

    private func pixel(_ point: CGPoint, _ scale: Double) -> CGPoint { CGPoint(x: point.x / scale, y: point.y / scale) }

    @ViewBuilder private func mark(_ line: Int, _ scale: Double, _ fill: Color, _ edge: Color) -> some View {
        if result.shot.lines.indices.contains(line) {
            let box = result.shot.lines[line].box
            RoundedRectangle(cornerRadius: 3)
                .fill(fill.opacity(0.28))
                .strokeBorder(edge, lineWidth: 1.5)
                .frame(width: box.width * scale + 8, height: box.height * scale + 6)
                .position(x: (box.x + box.width / 2) * scale, y: (box.y + box.height / 2) * scale)
        }
    }
}

private struct NothingFound: View {
    let model: SearchModel

    var body: some View {
        VStack(spacing: 10) {
            if model.status.counts.total == 0 {
                Text("아직 읽은 스크린샷이 없습니다")
                Button("폴더 고르기…", action: model.showSettings)
            } else {
                ForEach(Array(model.reasons.enumerated()), id: \.offset) { number, reason in
                    Text(reason).font(number == 0 ? .body : .callout).foregroundStyle(number == 0 ? .primary : .secondary)
                }
                if model.hidesSomeWords {
                    Button(action: model.showSomeWords) { KeyLabel("일부 단어만 맞는 \(model.answer.results.count.formatted())장 보기", "↩") }
                }
            }
        }
        .multilineTextAlignment(.center)
        .padding(24)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

/// 할 일과 그 단축키.
private struct KeyLabel: View {
    let title: String, key: String
    init(_ title: String, _ key: String) { self.title = title; self.key = key }

    var body: some View {
        HStack(spacing: 5) {
            Text(title)
            Text(key).foregroundStyle(.secondary)
        }
        .accessibilityElement()
        .accessibilityLabel(title)
    }
}

private struct Footer: View {
    let model: SearchModel

    var body: some View {
        HStack(spacing: 16) {
            if model.status.unreachable.isEmpty {
                Text(model.statusLine).foregroundStyle(model.status.trouble == nil ? .secondary : Color.red)
            } else {
                Button(model.statusLine, action: model.showSettings).buttonStyle(.plain).foregroundStyle(.red)
            }
            Spacer()
            if model.selected != nil {
                Button(action: model.openSelected) { KeyLabel("열기", "↩") }
                Button(action: model.revealSelected) { KeyLabel("Finder에서 보기", "⌘↩") }
                Button { model.copyImage() } label: { KeyLabel("이미지 복사", "⌘C") }
                Button { model.copyText() } label: { KeyLabel("글자 복사", "⌥⌘C") }
            }
        }
        .buttonStyle(.plain)
        .font(.callout)
        .lineLimit(1)
        .padding(.horizontal, 20)
        .frame(height: 38)
    }
}

/// 결과 한 줄에 보여줄 글. 맞은 곳이 잘리지 않게, 맞은 곳 조금 앞에서 시작한다.
enum Excerpt {
    static func text(of result: SearchResult) -> AttributedString {
        let lines = result.shot.lines
        guard !result.shot.isUnreadable else { return quiet("읽지 못한 이미지") }
        guard result.shot.width > 0 || !lines.isEmpty else { return quiet("아직 읽지 않았습니다") }
        guard !lines.isEmpty else { return quiet("글자가 없는 이미지") }
        guard !result.highlights.isEmpty else {
            // 아이콘을 "^" 같은 기호로 읽은 줄은 설명이 되지 않으니 건너뛴다.
            let telling = lines.lazy.map(\.text).filter { $0.contains { $0.isLetter || $0.isNumber } }.prefix(4)
            return AttributedString(telling.joined(separator: "  "))
        }

        let marks = Dictionary(grouping: result.highlights, by: \.line)
        var output = AttributedString()
        var previous: Int?
        for number in marks.keys.sorted().prefix(2) {
            if let previous { output += quiet(previous + 1 == number ? " " : "  …  ") }
            output += line(lines[number].text, marks[number]!.map(\.range))
            previous = number
        }
        return output
    }

    private static func line(_ text: String, _ marks: [Range<String.Index>]) -> AttributedString {
        let first = marks.map(\.lowerBound).min()!
        let start = text.index(first, offsetBy: -14, limitedBy: text.startIndex) ?? text.startIndex
        var output = start > text.startIndex ? quiet("…") : AttributedString()
        var place = start
        for mark in marks.sorted(by: { $0.lowerBound < $1.lowerBound }) where mark.lowerBound >= place {
            output += quiet(String(text[place..<mark.lowerBound]))
            var strong = AttributedString(String(text[mark]))
            strong.font = .body.bold()
            output += strong
            place = mark.upperBound
        }
        return output + quiet(String(text[place...]))
    }

    private static func quiet(_ text: String) -> AttributedString {
        var output = AttributedString(text)
        output.foregroundColor = .secondary
        return output
    }
}

enum TakenDate {
    /// 최근 목록을 나누는 제목. 같은 때에 찍은 것들 가운데 첫 번째에만 붙는다.
    static func headings(of results: [SearchResult], now: Date = .now) -> [SearchResult.ID: String] {
        var headings: [SearchResult.ID: String] = [:]
        var previous: String?
        for result in results {
            let heading = heading(result.shot.taken, now: now)
            if heading != previous { headings[result.id] = heading }
            previous = heading
        }
        return headings
    }

    private static func heading(_ date: Date, now: Date, calendar: Calendar = .current) -> String {
        if calendar.isDate(date, inSameDayAs: now) { return "오늘" }
        if let yesterday = calendar.date(byAdding: .day, value: -1, to: now), calendar.isDate(date, inSameDayAs: yesterday) { return "어제" }
        if calendar.isDate(date, equalTo: now, toGranularity: .weekOfYear) { return "이번 주" }
        let isThisYear = calendar.isDate(date, equalTo: now, toGranularity: .year)
        return isThisYear ? date.formatted(.dateTime.month(.wide)) : date.formatted(.dateTime.year().month(.wide))
    }

    static func text(_ date: Date, now: Date = .now, calendar: Calendar = .current) -> String {
        let time = date.formatted(.dateTime.hour().minute())
        if calendar.isDate(date, inSameDayAs: now) { return "오늘 \(time)" }
        if let yesterday = calendar.date(byAdding: .day, value: -1, to: now), calendar.isDate(date, inSameDayAs: yesterday) { return "어제 \(time)" }
        let isThisYear = calendar.isDate(date, equalTo: now, toGranularity: .year)
        return isThisYear ? date.formatted(.dateTime.month().day().weekday().hour().minute()) : date.formatted(.dateTime.year().month().day())
    }
}
