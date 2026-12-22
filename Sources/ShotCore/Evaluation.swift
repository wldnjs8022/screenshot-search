import Foundation

/// `eval/`의 검색어로 검색이 얼마나 잘 되는지 잰다.
public struct Evaluation: Sendable {
    public struct Question: Decodable, Sendable {
        public let id, text, type: String
        public let relevant: [String]
        /// 주제가 스치기만 하는 이미지. 정답도 오답도 아니어서 순위에서 뺀다.
        public let borderline: [String]
    }

    public struct Score: Sendable, Equatable {
        public var questions = 0
        /// 정답이 1위인 검색어 수.
        public var first = 0
        /// 정답이 5위 안에 있는 검색어 수.
        public var topFive = 0
        /// `topFive` 가운데 모든 단어가 아니라 일부 단어로만 찾은 것.
        public var topFiveBySomeWords = 0
        /// 결과가 있는데 정답은 하나도 없는 검색어 수.
        public var onlyWrong = 0
        /// `onlyWrong` 가운데 일부 단어만 맞은 것. 앱은 이것을 바로 보여주지 않고, 보겠다고 할 때만 보여준다.
        public var onlyWrongBySomeWords = 0
        public var nothing = 0
    }

    public struct Outcome: Sendable {
        public let question: Question
        /// 첫 정답의 순위. 없으면 nil.
        public let rank: Int?
        public let kind: MatchKind
        public let reading: String?
        public let count: Int
    }

    public static let types = ["exact", "partial", "typo", "paraphrase", "crosslingual", "descriptive", "visual"]

    public let folder: URL
    public let questions: [Question]

    public init(folder: URL, questions file: URL? = nil) throws {
        self.folder = folder
        questions = try Self.lines(of: file ?? folder.appending(path: "queries.jsonl"))
    }

    static func lines<T: Decodable>(of url: URL) throws -> [T] {
        try String(contentsOf: url, encoding: .utf8).split(separator: "\n").map { try JSONDecoder().decode(T.self, from: Data($0.utf8)) }
    }

    private struct Recognized: Codable {
        struct Line: Codable { let text: String; let box: [Double] }
        let id: String
        var width: Int?
        var height: Int?
        let lines: [Line]
    }

    /// 저장해 둔 글자(`ocr.jsonl`)로 라이브러리를 만든다. 이미지를 다시 읽지 않아 빠르다.
    /// 같은 정도로 맞으면 최근 것이 앞에 오므로, `shuffle`을 주면 찍은 순서를 섞는다.
    public func libraryFromStoredText(_ file: URL? = nil, shuffle: UInt64? = nil) async throws -> Library {
        let documents: [Recognized] = try Self.lines(of: file ?? folder.appending(path: "ocr.jsonl"))
        let library = try Library(at: nil)
        let images = try await library.addFolder(folder.appending(path: "images"), includingEveryImage: true)
        var places = Array(documents.indices)
        if let shuffle {
            var random = SplitMix(state: shuffle)
            places.shuffle(using: &random)
        }
        let stamps = zip(places, documents).map { number, document in
            // 열 시간에 한 장씩 찍은 것으로 한다.
            FileStamp(path: document.id + ".png", file: Int64(number + 1), size: 1, modified: 1, taken: 1_797_900_000 - Double(number) * 36_000)
        }
        try await library.reconcile(folder: images.id, with: stamps)
        var texts: [String: Recognized] = [:]
        for document in documents { texts[document.id] = document }
        while let job = try await library.nextJob() {
            let document = texts[job.url.deletingPathExtension().lastPathComponent]!
            let reading = Reading(width: document.width ?? 0, height: document.height ?? 0, lines: document.lines.map {
                TextLine(text: $0.text, box: Box(x: $0.box[0], y: $0.box[1], width: $0.box[2], height: $0.box[3]))
            })
            try await library.save(reading, for: job)
        }
        return library
    }

    /// 이미지를 직접 읽어서 라이브러리를 만든다. 글자 읽기부터 검색까지 앱과 같은 길을 지난다.
    public func libraryFromImages(reader: any ImageReader) async throws -> Library {
        let library = try Library(at: nil)
        try await library.addFolder(folder.appending(path: "images"), includingEveryImage: true)
        let indexer = Indexer(library: library, reader: reader)
        await indexer.scan()
        await indexer.waitUntilDone()
        await reader.rest()
        return library
    }

    /// 읽은 글자를 `ocr.jsonl`에 쓰는 모양으로 저장한다.
    public func saveText(of library: Library, to file: URL) async throws {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
        let shots = try await library.search("", limit: .max).results.map(\.shot)
        let lines = try shots.map { shot in
            let recognized = Recognized(id: shot.url.deletingPathExtension().lastPathComponent, width: shot.width, height: shot.height,
                                        lines: shot.lines.map { .init(text: $0.text, box: [$0.box.x, $0.box.y, $0.box.width, $0.box.height]) })
            return (recognized.id, String(decoding: try encoder.encode(recognized), as: UTF8.self))
        }
        try Data((lines.sorted { $0.0 < $1.0 }.map(\.1).joined(separator: "\n") + "\n").utf8).write(to: file)
    }

    /// 속도를 재려고, 평가 자료의 줄을 섞어 만든 이미지로 채운 라이브러리.
    public func libraryOfMixedLines(count: Int) async throws -> Library {
        let documents: [Recognized] = try Self.lines(of: folder.appending(path: "ocr.jsonl"))
        let lines = documents.flatMap(\.lines).map(\.text)
        let library = try Library(at: nil)
        let images = try await library.addFolder(folder.appending(path: "mixed"), includingEveryImage: true)
        try await library.reconcile(folder: images.id, with: (1...count).map {
            FileStamp(path: "\($0).png", file: Int64($0), size: 1, modified: 1, taken: Double($0))
        })
        var random = SplitMix(state: 20_261_222)
        while let job = try await library.nextJob() {
            let picked = (0..<Int.random(in: 10...60, using: &random)).map { _ in lines[Int.random(in: lines.indices, using: &random)] }
            try await library.save(Reading(width: 0, height: 0, lines: picked.map { TextLine(text: $0, box: Box(x: 0, y: 0, width: 0, height: 0)) }), for: job)
        }
        return library
    }

    /// 돌릴 때마다 같은 순서를 주는 난수.
    private struct SplitMix: RandomNumberGenerator {
        var state: UInt64
        mutating func next() -> UInt64 {
            state &+= 0x9E37_79B9_7F4A_7C15
            var mixed = (state ^ (state >> 30)) &* 0xBF58_476D_1CE4_E5B9
            mixed = (mixed ^ (mixed >> 27)) &* 0x94D0_49BB_1331_11EB
            return mixed ^ (mixed >> 31)
        }
    }

    /// `step`을 주면 그만큼 건너뛰며 일부만 물어본다.
    public func run(on library: Library, every step: Int = 1) async throws -> [Outcome] {
        var outcomes: [Outcome] = []
        for number in stride(from: 0, to: questions.count, by: step) {
            let question = questions[number]
            let found = try await library.search(question.text)
            let ranked = found.results.map { $0.shot.url.deletingPathExtension().lastPathComponent }.filter { !question.borderline.contains($0) }
            let place = ranked.firstIndex(where: question.relevant.contains)
            outcomes.append(Outcome(question: question, rank: place.map { $0 + 1 }, kind: found.kind, reading: found.reading, count: ranked.count))
        }
        return outcomes
    }

    public static func scores(of outcomes: [Outcome]) -> [String: Score] {
        var scores: [String: Score] = [:]
        for outcome in outcomes {
            var score = scores[outcome.question.type] ?? Score()
            score.questions += 1
            if outcome.rank == 1 { score.first += 1 }
            if let rank = outcome.rank, rank <= 5 {
                score.topFive += 1
                if outcome.kind == .someWords { score.topFiveBySomeWords += 1 }
            }
            if outcome.count == 0 { score.nothing += 1 } else if outcome.rank == nil {
                score.onlyWrong += 1
                if outcome.kind == .someWords { score.onlyWrongBySomeWords += 1 }
            }
            scores[outcome.question.type] = score
        }
        return scores
    }
}
