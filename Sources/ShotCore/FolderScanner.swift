import CoreServices
import Foundation
import ImageIO

/// 폴더 안의 스크린샷 파일을 훑는다. 하위 폴더, 숨김 파일, 심볼릭 링크는 보지 않는다.
public struct FolderScanner {
    private static let extensions: Set = ["png", "jpg", "jpeg", "heic", "heif", "tif", "tiff", "webp", "gif", "bmp"]
    /// macOS, 휴대폰, CleanShot X, Shottr가 붙이는 이름.
    private static let names = ["스크린샷", "Screenshot", "Screen Shot", "CleanShot", "SCR-20", "SCR_20"]

    /// 파일을 열어 봐야 아는 것은 한 번만 확인한다.
    private var opened: [Int64: (modified: Double, isScreenshot: Bool)] = [:]

    public init() {}

    /// 폴더를 열 수 없으면 오류를 낸다. 빈 폴더로 착각하면 색인이 모두 지워진다.
    /// `known`은 이미 목록에 있는 파일이다.
    public mutating func scan(_ folder: Folder, known: [FileStamp] = []) throws -> [FileStamp] {
        let images = try Self.images(in: folder.path)
        return folder.includesEveryImage ? images : screenshots(among: images, in: folder.path, known: known)
    }

    mutating func screenshots(among images: [FileStamp], in folder: String, known: [FileStamp]) -> [FileStamp] {
        let names = Set(known.map(\.path)), numbers = Set(known.map(\.file))
        return images.filter { image in
            // iCloud에만 있는 파일은 열어 볼 수 없다. 전에 스크린샷으로 알아본 것이면 그대로 둔다. 빼면 읽어 둔 글자가 지워진다.
            if image.isOnlyInCloud, names.contains(image.path) || numbers.contains(image.file) { return true }
            return isScreenshot(image, at: (folder as NSString).appendingPathComponent(image.path))
        }
    }

    /// 폴더를 고를 때 보여줄 숫자.
    public mutating func count(in path: String) throws -> (screenshots: Int, images: Int) {
        let images = try Self.images(in: path)
        return (images.count { isScreenshot($0, at: (path as NSString).appendingPathComponent($0.path)) }, images.count)
    }

    private static func images(in folder: String) throws -> [FileStamp] {
        let images: [FileStamp] = try FileManager.default.contentsOfDirectory(atPath: folder).compactMap { name in
            guard !name.hasPrefix("."), extensions.contains((name as NSString).pathExtension.lowercased()) else { return nil }
            var info = stat()
            guard lstat((folder as NSString).appendingPathComponent(name), &info) == 0, info.st_mode & S_IFMT == S_IFREG, info.st_size > 0 else { return nil }
            let modified = Double(info.st_mtimespec.tv_sec) + Double(info.st_mtimespec.tv_nsec) / 1e9
            let created = Double(info.st_birthtimespec.tv_sec) + Double(info.st_birthtimespec.tv_nsec) / 1e9
            return FileStamp(path: name, file: Int64(bitPattern: UInt64(info.st_ino)), size: Int64(info.st_size), modified: modified,
                             taken: created > 0 ? min(created, modified) : modified,
                             isOnlyInCloud: info.st_flags & UInt32(SF_DATALESS) != 0)
        }
        // 훑는 도중에 디스크를 빼면 남은 파일이 모두 없어진 것처럼 보인다.
        guard access(folder, X_OK) == 0 else { throw CocoaError(.fileReadUnknown) }
        return images
    }

    private mutating func isScreenshot(_ stamp: FileStamp, at path: String) -> Bool {
        let name = stamp.path.precomposedStringWithCanonicalMapping
        if Self.names.contains(where: name.hasPrefix) { return true }
        // macOS가 찍은 파일에는 이 표시가 붙는다. 이름을 바꿔도 남는다.
        if getxattr(path, "com.apple.metadata:kMDItemIsScreenCapture", nil, 0, 0, XATTR_NOFOLLOW) >= 0 { return true }
        // 표시는 다른 기기를 거치면 떨어진다. 아이폰과 맥의 스크린샷은 파일 안에도 "Screenshot"이라고 적혀 있다.
        guard !stamp.isOnlyInCloud else { return false }
        if let known = opened[stamp.file], known.modified == stamp.modified { return known.isScreenshot }
        let result = Self.saysScreenshot(URL(filePath: path))
        opened[stamp.file] = (stamp.modified, result)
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
        private let folder: String?
        let run: @Sendable () -> Void

        init(_ path: String, _ run: @escaping @Sendable () -> Void) {
            folder = realpath(path, nil).map { resolved in defer { free(resolved) }; return String(cString: resolved).lowercased() }
            self.run = run
        }

        func concerns(_ path: String, _ flags: FSEventStreamEventFlags) -> Bool {
            let unsure = kFSEventStreamEventFlagMustScanSubDirs | kFSEventStreamEventFlagRootChanged
            guard let folder, flags & UInt32(unsure) == 0 else { return true }
            return (path.hasSuffix("/") ? String(path.dropLast()) : path).lowercased() == folder
        }
    }
    private var stream: FSEventStreamRef?

    init?(path: String, changed: @escaping @Sendable () -> Void) {
        var context = FSEventStreamContext(version: 0, info: Unmanaged.passRetained(Action(path, changed)).toOpaque(), retain: nil,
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
