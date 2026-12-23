import CoreServices
import Foundation
import ImageIO
import Synchronization

/// 폴더 안의 스크린샷 파일을 훑는다. 하위 폴더, 숨김 파일, 심볼릭 링크는 보지 않는다.
///
/// 디스크가 대답하지 않으면 부른 스레드가 몇 분이고 멈춘다. 그래도 되는 곳에서 불러야 하고, 여러 곳에서 한꺼번에 불러도 된다.
public final class FolderScanner: Sendable {
    private static let extensions: Set = ["png", "jpg", "jpeg", "heic", "heif", "tif", "tiff", "webp", "gif", "bmp"]
    /// macOS, 휴대폰, CleanShot X, Shottr가 붙이는 이름.
    private static let names = ["스크린샷", "Screenshot", "Screen Shot", "CleanShot", "SCR-20", "SCR_20"]

    /// 파일을 열어 봐야 아는 것은 한 번만 확인한다.
    private let opened = Mutex<[Int64: (modified: Double, isScreenshot: Bool)]>([:])
    /// 모든 이미지를 넣던 폴더. '스크린샷만'으로 바꾼 직후에는, 목록에 있다고 해서 스크린샷인 것은 아니다.
    private let tookEveryImage = Mutex<Set<Int64>>([])
    private let before: @Sendable (String) -> Void

    /// `before`는 디스크를 만지기 전에 폴더나 파일의 자리를 주고 부른다. 시험에서 대답하지 않는 디스크를 흉내 낼 때 쓴다.
    public init(before: @escaping @Sendable (String) -> Void = { _ in }) { self.before = before }

    /// 폴더의 파일과, 그것을 본 디스크.
    public typealias Files = (list: [FileStamp], disk: String?)

    /// 폴더를 열 수 없으면 오류를 낸다. 빈 폴더로 착각하면 색인이 모두 지워진다.
    /// `known`은 이미 목록에 있는 파일이다.
    public func scan(_ folder: Folder, known: [FileStamp] = []) throws -> Files {
        before(folder.path)
        let disk = Self.disk(of: folder.path), images = try Self.images(in: folder.path, known: known)
        // 디스크를 이 폴더 자리에 바로 붙여 쓰다가 떼면 빈 폴더가 남는다. 이미지를 모두 지운 것이 아니라 디스크가 없는 것이다.
        let isElsewhere = folder.disk != nil && folder.disk != disk && !known.isEmpty && Set(images.map(\.path)).isDisjoint(with: known.map(\.path))
        guard !isElsewhere, disk == Self.disk(of: folder.path) else { throw CocoaError(.fileReadUnknown) }
        if folder.includesEveryImage { _ = tookEveryImage.withLock { $0.insert(folder.id) }; return (images, disk) }
        let isSwitched = tookEveryImage.withLock { $0.remove(folder.id) } != nil
        return (screenshots(among: images, in: folder.path, known: isSwitched ? [] : known), disk)
    }

    func screenshots(among images: [FileStamp], in folder: String, known: [FileStamp]) -> [FileStamp] {
        let names = Set(known.map(\.path)), numbers = Set(known.map(\.file))
        return images.filter { image in
            // 열어 볼 수 없으면 전에 스크린샷으로 알아본 것인지로 정한다. 빼면 읽어 둔 글자가 지워진다.
            isScreenshot(image, at: (folder as NSString).appendingPathComponent(image.path)) ?? (names.contains(image.path) || numbers.contains(image.file))
        }
    }

    /// 폴더를 고를 때 보여줄 숫자.
    public func count(in path: String) throws -> (screenshots: Int, images: Int) {
        let images = try Self.images(in: path)
        return (images.count { isScreenshot($0, at: (path as NSString).appendingPathComponent($0.path)) == true }, images.count)
    }

    /// 이 폴더가 들어 있는 디스크가 붙은 자리.
    static func disk(of path: String) -> String? {
        var info = statfs()
        guard statfs(path, &info) == 0 else { return nil }
        return withUnsafePointer(to: &info.f_mntonname) { $0.withMemoryRebound(to: CChar.self, capacity: Int(MAXPATHLEN)) { String(cString: $0) } }
    }

    /// 파일을 끝까지 읽어 본다. 디스크가 대답하지 않으면 돌아오지 않는다.
    func readThrough(_ url: URL) {
        let path = url.path(percentEncoded: false)
        before(path)
        let file = open(path, O_RDONLY)
        guard file >= 0 else { return }
        defer { close(file) }
        var part = [UInt8](repeating: 0, count: 1 << 18)
        while read(file, &part, part.count) > 0 {}
    }

    private static func images(in folder: String, known: [FileStamp] = []) throws -> [FileStamp] {
        lazy var stamps = Dictionary(known.map { ($0.path, $0) }) { $1 }
        let images: [FileStamp] = try FileManager.default.contentsOfDirectory(atPath: folder).compactMap { name in
            guard !name.hasPrefix("."), extensions.contains((name as NSString).pathExtension.lowercased()) else { return nil }
            var info = stat()
            // 디스크가 빠지거나 네트워크가 끊기면 목록에 있는 파일도 볼 수 없다. 없어진 것이 아니므로 알던 대로 둔다.
            // 정말 그 사이에 지운 파일이면 다음에 훑을 때는 목록에 없다.
            guard lstat((folder as NSString).appendingPathComponent(name), &info) == 0 else { return stamps[name] }
            guard info.st_mode & S_IFMT == S_IFREG, info.st_size > 0 else { return nil }
            let modified = Double(info.st_mtimespec.tv_sec) + Double(info.st_mtimespec.tv_nsec) / 1e9
            let created = Double(info.st_birthtimespec.tv_sec) + Double(info.st_birthtimespec.tv_nsec) / 1e9
            return FileStamp(path: name, file: Int64(bitPattern: UInt64(info.st_ino)), size: Int64(info.st_size), modified: modified,
                             taken: created > 0 ? min(created, modified) : modified,
                             isOnlyInCloud: info.st_flags & UInt32(SF_DATALESS) != 0)
        }
        guard access(folder, X_OK) == 0 else { throw CocoaError(.fileReadUnknown) }
        return images
    }

    /// 열어 봐야 아는데 열 수 없으면 nil. iCloud에만 있거나, 훑는 사이에 디스크가 빠진 것이다.
    private func isScreenshot(_ stamp: FileStamp, at path: String) -> Bool? {
        let name = stamp.path.precomposedStringWithCanonicalMapping
        if Self.names.contains(where: name.hasPrefix) { return true }
        // macOS가 찍은 파일에는 이 표시가 붙는다. 이름을 바꿔도 남는다.
        if getxattr(path, "com.apple.metadata:kMDItemIsScreenCapture", nil, 0, 0, XATTR_NOFOLLOW) >= 0 { return true }
        // 표시는 다른 기기를 거치면 떨어진다. 아이폰과 맥의 스크린샷은 파일 안에도 "Screenshot"이라고 적혀 있다.
        guard !stamp.isOnlyInCloud else { return nil }
        if let known = opened.withLock({ $0[stamp.file] }), known.modified == stamp.modified { return known.isScreenshot }
        let result = Self.saysScreenshot(URL(filePath: path))
        guard result || access(path, R_OK) == 0 else { return nil }
        opened.withLock { $0[stamp.file] = (stamp.modified, result) }
        return result
    }

    private static func saysScreenshot(_ url: URL) -> Bool {
        guard let source = CGImageSourceCreateWithURL(url as CFURL, [kCGImageSourceShouldCache: false] as CFDictionary),
              let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any],
              let exif = properties[kCGImagePropertyExifDictionary] as? [CFString: Any]
        else { return false }
        return exif[kCGImagePropertyExifUserComment] as? String == "Screenshot"
    }
}

/// 폴더가 바뀌면 알려준다. 무엇이 바뀌었는지는 믿지 않고, 폴더를 다시 훑는 신호로만 쓴다.
/// 하위 폴더에서 일어난 일은 전하지 않는다. 데스크탑 아래에서 빌드라도 돌면 쉬지 않고 훑게 된다.
final class FolderWatcher: @unchecked Sendable {
    private final class Action {
        private let folder: String
        let run: @Sendable () -> Void

        init(_ folder: String, _ run: @escaping @Sendable () -> Void) {
            self.folder = folder.lowercased()
            self.run = run
        }

        func concerns(_ path: String, _ flags: FSEventStreamEventFlags) -> Bool {
            let unsure = kFSEventStreamEventFlagMustScanSubDirs | kFSEventStreamEventFlagRootChanged
            guard flags & UInt32(unsure) == 0 else { return true }
            return (path.hasSuffix("/") ? String(path.dropLast()) : path).lowercased() == folder
        }
    }
    private var stream: FSEventStreamRef?

    /// 없는 폴더면 nil. 없는 폴더에 걸어 둔 감시는 나중에 폴더가 생겨도 조용할 수 있다.
    init?(path: String, changed: @escaping @Sendable () -> Void) {
        guard let resolved = realpath(path, nil) else { return nil }
        defer { free(resolved) }
        var context = FSEventStreamContext(version: 0, info: Unmanaged.passRetained(Action(String(cString: resolved), changed)).toOpaque(), retain: nil,
                                           release: { $0.map { Unmanaged<Action>.fromOpaque($0).release() } }, copyDescription: nil)
        let flags = kFSEventStreamCreateFlagNoDefer | kFSEventStreamCreateFlagWatchRoot
        stream = FSEventStreamCreate(nil, { _, info, count, paths, flags, _ in
            guard let info else { return }
            let action = Unmanaged<Action>.fromOpaque(info).takeUnretainedValue()
            let names = paths.assumingMemoryBound(to: UnsafePointer<CChar>.self)
            if (0..<count).contains(where: { action.concerns(String(cString: names[$0]), flags[$0]) }) { action.run() }
        }, &context, [path] as CFArray, FSEventStreamEventId(kFSEventStreamEventIdSinceNow), 0.3, UInt32(flags))
        guard let stream else { return nil }
        FSEventStreamSetDispatchQueue(stream, DispatchQueue.global(qos: .utility))
        FSEventStreamStart(stream)
    }

    deinit {
        guard let stream else { return }
        FSEventStreamStop(stream)
        FSEventStreamInvalidate(stream)
        FSEventStreamRelease(stream)
    }
}
