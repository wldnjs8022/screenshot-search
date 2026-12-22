import CoreServices
import Foundation
import ImageIO

/// 폴더 안의 스크린샷 파일을 훑는다. 하위 폴더, 숨김 파일, 심볼릭 링크는 보지 않는다.
public struct FolderScanner {
    private static let extensions: Set = ["png", "jpg", "jpeg", "heic", "heif", "tif", "tiff", "webp", "gif", "bmp"]
    private static let names = ["스크린샷", "Screenshot", "Screen Shot", "CleanShot"]

    /// 파일을 열어 봐야 아는 것은 한 번만 확인한다.
    private var opened: [Int64: (modified: Double, isScreenshot: Bool)] = [:]

    public init() {}

    /// 폴더를 열 수 없으면 오류를 낸다. 빈 폴더로 착각하면 색인이 모두 지워진다.
    public mutating func scan(_ folder: Folder) throws -> [FileStamp] {
        var stamps: [FileStamp] = []
        for name in try FileManager.default.contentsOfDirectory(atPath: folder.path) {
            guard !name.hasPrefix("."), Self.extensions.contains((name as NSString).pathExtension.lowercased()) else { continue }
            let path = (folder.path as NSString).appendingPathComponent(name)
            var info = stat()
            guard lstat(path, &info) == 0, info.st_mode & S_IFMT == S_IFREG, info.st_size > 0 else { continue }
            let modified = Double(info.st_mtimespec.tv_sec) + Double(info.st_mtimespec.tv_nsec) / 1e9
            let created = Double(info.st_birthtimespec.tv_sec) + Double(info.st_birthtimespec.tv_nsec) / 1e9
            let stamp = FileStamp(path: name, file: Int64(bitPattern: UInt64(info.st_ino)), size: Int64(info.st_size), modified: modified,
                                  taken: created > 0 ? min(created, modified) : modified,
                                  isOnlyInCloud: info.st_flags & UInt32(SF_DATALESS) != 0)
            if folder.includesEveryImage || isScreenshot(stamp, at: path) { stamps.append(stamp) }
        }
        return stamps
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
final class FolderWatcher: @unchecked Sendable {
    private final class Action { let run: @Sendable () -> Void; init(_ run: @escaping @Sendable () -> Void) { self.run = run } }
    private var stream: FSEventStreamRef?

    init?(path: String, changed: @escaping @Sendable () -> Void) {
        var context = FSEventStreamContext(version: 0, info: Unmanaged.passRetained(Action(changed)).toOpaque(), retain: nil,
                                           release: { $0.map { Unmanaged<Action>.fromOpaque($0).release() } }, copyDescription: nil)
        let flags = kFSEventStreamCreateFlagNoDefer | kFSEventStreamCreateFlagWatchRoot
        stream = FSEventStreamCreate(nil, { _, info, _, _, _, _ in
            if let info { Unmanaged<Action>.fromOpaque(info).takeUnretainedValue().run() }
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
