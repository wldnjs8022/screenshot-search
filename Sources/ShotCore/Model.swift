import Foundation

/// 이미지에서 읽은 한 줄. 위치는 이미지 왼쪽 위에서 잰 픽셀이다.
public struct TextLine: Sendable, Codable, Equatable {
    public var text: String
    public var box: Box

    public init(text: String, box: Box) {
        self.text = text
        self.box = box
    }
}

public struct Box: Sendable, Codable, Equatable {
    public var x, y, width, height: Double

    public init(x: Double, y: Double, width: Double, height: Double) {
        self.x = x; self.y = y; self.width = width; self.height = height
    }

    public var maxX: Double { x + width }
    public var maxY: Double { y + height }
}

/// 이미지 하나를 읽은 결과.
public struct Reading: Sendable, Codable, Equatable {
    public var width: Int
    public var height: Int
    public var lines: [TextLine]

    public init(width: Int, height: Int, lines: [TextLine]) {
        self.width = width
        self.height = height
        self.lines = lines
    }
}

/// 폴더에서 본 파일의 겉모습. 내용은 열지 않는다.
public struct FileStamp: Sendable, Equatable {
    /// 폴더 안의 파일 이름. 파일 시스템이 준 그대로 둔다.
    public var path: String
    /// 파일 번호. 이름을 바꿔도 그대로다.
    public var file: Int64
    public var size: Int64
    public var modified: Double
    /// 찍은 시각.
    public var taken: Double
    /// iCloud에만 있어서 열면 내려받게 되는 파일.
    public var isOnlyInCloud: Bool

    public init(path: String, file: Int64, size: Int64, modified: Double, taken: Double, isOnlyInCloud: Bool = false) {
        self.path = path; self.file = file; self.size = size
        self.modified = modified; self.taken = taken; self.isOnlyInCloud = isOnlyInCloud
    }
}

public struct Folder: Sendable, Identifiable, Equatable {
    public let id: Int64
    public let path: String
    /// 스크린샷이 아닌 이미지도 모두 넣는다.
    public var includesEveryImage: Bool
    /// 폴더를 고를 때 그 폴더가 들어 있던 디스크가 붙은 자리.
    public let disk: String?

    public var url: URL { URL(filePath: path, directoryHint: .isDirectory) }
}

public struct Shot: Sendable, Identifiable, Equatable {
    public let id: Int64
    public let url: URL
    public let taken: Date
    public let width: Int
    public let height: Int
    public let lines: [TextLine]
    /// 깨졌거나 너무 큰 이미지라 읽기를 포기했다.
    public let isUnreadable: Bool
}

/// 결과 한 줄에서 굵게 표시할 곳.
public struct Highlight: Sendable, Equatable {
    /// `Shot.lines`의 몇 번째 줄인지.
    public let line: Int
    /// 그 줄 안에서 맞은 부분.
    public let range: Range<String.Index>
}

public struct SearchResult: Sendable, Identifiable {
    public let shot: Shot
    public let highlights: [Highlight]
    public var id: Int64 { shot.id }
}

public struct SearchResults: Sendable {
    public var results: [SearchResult] = []
    public var kind = MatchKind.asTyped
    /// 자판을 바꾸거나 오타를 고쳐서 찾았으면, 그 검색어.
    public var reading: String?
    /// 어느 스크린샷에도 없는 단어. 오타까지 고쳐 봤을 때만 채운다.
    public var missing: [String] = []
    public init() {}
}

public struct LibraryCounts: Sendable, Equatable {
    public var read = 0
    public var waiting = 0
    public var failed = 0
    public var onlyInCloud = 0
    public init() {}
    public var total: Int { read + waiting + failed + onlyInCloud }
}
