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
        public var nothing = 0
    }

    public struct Outcome: Sendable {
        public let question: Question
        /// 첫 정답의 순위. 없으면 nil.
        public let rank: Int?
        public let kind: MatchKind?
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

    private struct Recognized: Decodable {
        struct Line: Decodable { let text: String; let box: [Double] }
        let id: String
        let lines: [Line]
    }

    /// 저장해 둔 글자(`ocr-default.jsonl`)로 라이브러리를 만든다. 이미지를 다시 읽지 않아 빠르다.
    public func libraryFromStoredText(_ file: URL? = nil) async throws -> Library {
        let documents: [Recognized] = try Self.lines(of: file ?? folder.appending(path: "ocr-default.jsonl"))
        let library = try Library(at: nil)
        let images = try await library.addFolder(folder.appending(path: "images"), includingEveryImage: true)
        let stamps = documents.enumerated().map { number, document in
            FileStamp(path: document.id + ".png", file: Int64(number + 1), size: 1, modified: 1, taken: Double(documents.count - number))
        }
        try await library.reconcile(folder: images.id, with: stamps)
        var texts: [String: Recognized] = [:]
        for document in documents { texts[document.id] = document }
        while let job = try await library.nextJob() {
            let lines = texts[job.url.deletingPathExtension().lastPathComponent]!.lines
            let reading = Reading(width: 0, height: 0, lines: lines.map {
                TextLine(text: $0.text, box: Box(x: $0.box[0], y: $0.box[1], width: $0.box[2], height: $0.box[3]))
            })
            try await library.save(reading, for: job)
        }
        return library
    }

    public func run(on library: Library) async throws -> [Outcome] {
        var outcomes: [Outcome] = []
        for question in questions {
            let found = try await library.search(question.text)
            let ranked = found.results
                .map { (id: $0.shot.url.deletingPathExtension().lastPathComponent, kind: $0.kind) }
                .filter { !question.borderline.contains($0.id) }
            let place = ranked.firstIndex { question.relevant.contains($0.id) }
            outcomes.append(Outcome(question: question, rank: place.map { $0 + 1 }, kind: ranked.first?.kind, reading: found.reading, count: ranked.count))
        }
        return outcomes
    }

    public static func scores(of outcomes: [Outcome]) -> [String: Score] {
        var scores: [String: Score] = [:]
        for outcome in outcomes {
            var score = scores[outcome.question.type] ?? Score()
            score.questions += 1
            if outcome.rank == 1 { score.first += 1 }
            if let rank = outcome.rank, rank <= 5 { score.topFive += 1 }
            if outcome.count == 0 { score.nothing += 1 }
            scores[outcome.question.type] = score
        }
        return scores
    }
}
