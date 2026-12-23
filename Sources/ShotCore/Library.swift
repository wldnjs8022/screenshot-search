import Foundation

/// 스크린샷 목록과 거기서 읽은 글자를 보관하고 검색한다. 파일 하나(SQLite)에 모두 들어 있다.
///
/// 읽은 글자에는 비밀번호나 계좌번호가 있을 수 있다. 그래서 파일은 내 계정만 읽을 수 있게 만들고,
/// 지운 내용은 파일 안에서도 없앤다.
public actor Library {
    private let url: URL?
    private let waiting: Int32
    private var database: Database
    private var needsCleaning = true
    /// 표의 모양이나 글자를 다듬는 규칙(`SearchText`, `Hangul.keys`)이 바뀌면 올린다. 이미지를 다시 읽지 않고 색인만 새로 만든다.
    /// 2까지는 많이 지웠을 때 지운 글자의 조각이 색인에 남을 수 있었다.
    static let version: Int64 = 3
    /// 읽는 방법이 바뀌면 올린다. 낮은 숫자로 읽어 둔 이미지는 다음에 열 때 다시 읽는다.
    public static let recipe = 1
    /// 긴 글을 붙여 넣으면 앞부분만 본다.
    private static let longestQuery = 200
    /// 이만큼 실패하면 포기한다.
    public static let maximumAttempts = 3

    private enum State: Int64 { case waiting = 0, read, failed, onlyInCloud }

    /// 앱의 색인이 있는 자리. 명령줄 도구는 열지 않는다.
    public static let standardLocation = URL.applicationSupportDirectory.appending(path: "ScreenshotSearch/library.sqlite")

    /// `url`이 nil이면 메모리에만 만든다(시험용).
    public init(at url: URL?) throws { try self.init(at: url, waiting: 5_000) }

    /// 다른 프로세스가 색인을 쓰고 있으면 `waiting`밀리초까지 기다린다.
    init(at url: URL?, waiting: Int32) throws {
        (self.url, self.waiting) = (url, waiting)
        database = try Self.open(url, waiting: waiting)
        // 지우는 도중에 앱이 꺼졌을 수 있다. 파일을 처음부터 끝까지 읽으므로 깨진 곳이 있으면 여기서 드러난다.
        needsCleaning = try !Self.clean(database)
    }

    private static func open(_ url: URL?, waiting: Int32) throws -> Database {
        if let url { try prepareFile(at: url) }
        let database = try Database(path: url?.path(percentEncoded: false) ?? ":memory:", waiting: waiting)
        try database.execute("""
            PRAGMA journal_mode = WAL;
            PRAGMA synchronous = NORMAL;
            PRAGMA secure_delete = ON;
            PRAGMA foreign_keys = ON;
            PRAGMA temp_store = MEMORY;
            PRAGMA cache_size = -32000;
            """)
        try createTables(in: database)
        return database
    }

    /// 색인 파일을 지운다. 이미지에서 다시 만들 수 있다.
    public static func remove(at url: URL) {
        for ending in ["", "-wal", "-shm"] { try? FileManager.default.removeItem(atPath: url.path(percentEncoded: false) + ending) }
    }

    private static func prepareFile(at url: URL) throws {
        let files = FileManager.default
        var folder = url.deletingLastPathComponent()
        // 직접 만든 폴더만 백업에서 뺀다. 원래 있던 폴더를 빼면 그 안의 남의 파일까지 백업되지 않는다.
        if !files.fileExists(atPath: folder.path(percentEncoded: false)) {
            try files.createDirectory(at: folder, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
            var values = URLResourceValues()
            values.isExcludedFromBackup = true
            try? folder.setResourceValues(values)
        }
        let path = url.path(percentEncoded: false)
        if !files.fileExists(atPath: path) {
            // SQLite는 -wal, -shm 파일을 본 파일과 같은 권한으로 만든다.
            files.createFile(atPath: path, contents: nil, attributes: [.posixPermissions: 0o600])
        }
    }

    private static func createTables(in database: Database) throws {
        let found = try database.rows("PRAGMA user_version") { $0.integer(0) }.first ?? 0
        guard found <= version else { throw DatabaseError(code: DatabaseError.newerApp, message: "더 새로운 앱이 만든 색인입니다.") }
        // 한 줄씩 지우면 1만 장에 1분 가까이 걸리고, 그동안 앱이 뜨지 않는다.
        if found < version { try database.execute("DROP TABLE IF EXISTS words") }
        try database.execute("""
            BEGIN IMMEDIATE;
            CREATE TABLE IF NOT EXISTS folder(
              id INTEGER PRIMARY KEY,
              path TEXT NOT NULL UNIQUE,
              every_image INTEGER NOT NULL DEFAULT 0
            );
            CREATE TABLE IF NOT EXISTS disk(
              folder INTEGER PRIMARY KEY REFERENCES folder(id) ON DELETE CASCADE,
              path TEXT NOT NULL
            );
            CREATE TABLE IF NOT EXISTS shot(
              id INTEGER PRIMARY KEY,
              folder INTEGER NOT NULL REFERENCES folder(id) ON DELETE CASCADE,
              path TEXT NOT NULL,
              file INTEGER NOT NULL,
              size INTEGER NOT NULL,
              modified REAL NOT NULL,
              taken REAL NOT NULL,
              state INTEGER NOT NULL DEFAULT 0,
              attempts INTEGER NOT NULL DEFAULT 0,
              width INTEGER NOT NULL DEFAULT 0,
              height INTEGER NOT NULL DEFAULT 0,
              recipe INTEGER NOT NULL DEFAULT 0,
              UNIQUE(folder, path)
            );
            CREATE INDEX IF NOT EXISTS shot_by_time ON shot(taken DESC);
            CREATE INDEX IF NOT EXISTS shot_by_state ON shot(state, taken DESC);
            CREATE TABLE IF NOT EXISTS reading(
              shot INTEGER PRIMARY KEY REFERENCES shot(id) ON DELETE CASCADE,
              text TEXT NOT NULL,
              boxes TEXT NOT NULL
            );
            CREATE VIRTUAL TABLE IF NOT EXISTS words USING fts5(keys, tokenize='trigram case_sensitive 1');
            CREATE VIRTUAL TABLE IF NOT EXISTS pieces USING fts5vocab(words, row);
            INSERT INTO words(words, rank) VALUES('secure-delete', 1);
            CREATE TRIGGER IF NOT EXISTS reading_gone AFTER DELETE ON reading BEGIN
              DELETE FROM words WHERE rowid = old.shot;
            END;
            COMMIT;
            """)
        if found < version {
            try database.transaction {
                for (shot, text) in try database.rows("SELECT shot, text FROM reading", [], { ($0.integer(0), $0.text(1) ?? "") }) {
                    try database.run("INSERT INTO words(rowid, keys) VALUES(?1, ?2)", .integer(shot), .text(indexed(text)))
                }
                try database.execute("PRAGMA user_version = \(version)")
            }
        }
        try database.run("UPDATE shot SET state = 0, attempts = 0 WHERE state = 1 AND recipe < ?1", .integer(Int64(recipe)))
        // 디스크가 꽉 찼을 때처럼 잠깐 생긴 문제로 포기했을 수 있다. 앱을 켤 때 한 번씩만 다시 해 본다.
        try database.run("UPDATE shot SET state = 0, attempts = ?1 WHERE state = 2", .integer(Int64(maximumAttempts - 1)))
    }

    // MARK: 폴더

    public func folders() throws -> [Folder] {
        try database.rows("SELECT id, folder.path, every_image, disk.path FROM folder LEFT JOIN disk ON disk.folder = id ORDER BY id") {
            Folder(id: $0.integer(0), path: $0.text(1) ?? "", includesEveryImage: $0.integer(2) != 0, disk: $0.text(3))
        }
    }

    /// 목록에 있는 폴더면 준다. 대소문자를 다르게 적었거나 심볼릭 링크로 적었어도 같은 폴더로 본다.
    public func folder(at url: URL) throws -> Folder? {
        let path = url.standardizedFileURL.path(percentEncoded: false)
        return try folders().first { $0.path == path || Self.isSameFolder($0.path, path) }
    }

    private static func isSameFolder(_ one: String, _ two: String) -> Bool {
        var first = stat(), second = stat()
        return stat(one, &first) == 0 && stat(two, &second) == 0 && first.st_dev == second.st_dev && first.st_ino == second.st_ino
    }

    @discardableResult
    public func addFolder(_ url: URL, includingEveryImage: Bool = false) throws -> Folder {
        let path = try folder(at: url)?.path ?? url.standardizedFileURL.path(percentEncoded: false)
        try database.run("""
            INSERT INTO folder(path, every_image) VALUES(?1, ?2)
            ON CONFLICT(path) DO UPDATE SET every_image = excluded.every_image
            """, .text(path), .integer(includingEveryImage ? 1 : 0))
        return try folders().first { $0.path == path }!
    }

    /// 옮기거나 이름을 바꾼 폴더를 다시 골랐다. 자리만 바꾸고 읽어 둔 글자는 그대로 둔다. 파일이 같으면 다시 읽지 않는다.
    public func moveFolder(_ id: Int64, to url: URL) throws {
        if let same = try folder(at: url), same.id != id { return try removeFolder(id) }
        try database.transaction {
            try database.run("UPDATE folder SET path = ?2 WHERE id = ?1", .integer(id), .text(url.standardizedFileURL.path(percentEncoded: false)))
            try database.run("DELETE FROM disk WHERE folder = ?1", .integer(id))
        }
    }

    public func removeFolder(_ id: Int64) throws {
        try database.transaction {
            try erase(try files(in: id).count) { try database.run("DELETE FROM folder WHERE id = ?1", .integer(id)) }
        }
        try clean()
    }

    // MARK: 파일 맞추기

    private struct Known { var id: Int64; var stamp: FileStamp; var state: State }

    private func known(in folder: Int64) throws -> [Known] {
        try database.rows("SELECT id, path, file, size, modified, taken, state FROM shot WHERE folder = ?1", [.integer(folder)]) {
            let state = State(rawValue: $0.integer(6)) ?? .waiting
            return Known(id: $0.integer(0), stamp: FileStamp(path: $0.text(1) ?? "", file: $0.integer(2), size: $0.integer(3), modified: $0.real(4),
                                                             taken: $0.real(5), isOnlyInCloud: state == .onlyInCloud), state: state)
        }
    }

    /// 목록에 있는 파일.
    public func files(in folder: Int64) throws -> [FileStamp] { try known(in: folder).map(\.stamp) }

    /// 폴더의 지금 모습과 비교해, 새 파일은 넣고 없어진 파일은 지운다. 이름만 바뀐 파일은 다시 읽지 않는다.
    /// 바뀐 것이 있으면 true. `disk`는 이 파일들을 본 디스크다. 나중에 폴더가 비어 보이면, 지운 것인지 디스크가 빠진 것인지 이것으로 가린다.
    @discardableResult
    public func reconcile(folder: Int64, with files: [FileStamp], on disk: String? = nil) throws -> Bool {
        if needsCleaning { try clean() }
        // 견주는 것부터 트랜잭션 안에서 한다. 앱이 두 개 켜져 있으면 그 사이에 다른 쪽이 같은 파일을 넣을 수 있다.
        let (hasChanged, hasErased) = try database.transaction {
            // 훑는 사이에 폴더를 뺐으면 할 일이 없다.
            guard try folders().contains(where: { $0.id == folder }) else { return (false, false) }
            if let disk, !files.isEmpty {
                try database.run("""
                    INSERT INTO disk(folder, path) VALUES(?1, ?2) ON CONFLICT(folder) DO UPDATE SET path = excluded.path WHERE disk.path != excluded.path
                    """, .integer(folder), .text(disk))
            }
            return try update(folder, to: files)
        }
        if hasErased { try clean() }
        return hasChanged
    }

    private func update(_ folder: Int64, to files: [FileStamp]) throws -> (hasChanged: Bool, hasErased: Bool) {
        var unseen: [String: Known] = [:]
        for item in try known(in: folder) { unseen[item.stamp.path] = item }
        var new: [FileStamp] = []
        var changed: [(Known, FileStamp)] = []

        for file in files {
            guard let item = unseen.removeValue(forKey: file.path) else { new.append(file); continue }
            // iCloud에만 있는 파일은 다시 읽을 수 없으므로, 파일 번호만 달라졌으면 읽어 둔 글자를 버리지 않는다.
            let sameContent = item.stamp.size == file.size && item.stamp.modified == file.modified && (item.stamp.file == file.file || file.isOnlyInCloud)
            let cloudChanged = (item.state == .onlyInCloud) != file.isOnlyInCloud && item.state != .read
            if !sameContent || cloudChanged { changed.append((item, file)) }
        }
        // 남은 것은 없어졌거나 이름이 바뀐 파일이다. 파일 번호와 크기, 수정 시각이 모두 같으면 이름만 바뀐 것으로 본다.
        var gone: [Int64: Known] = [:]
        for item in unseen.values { gone[item.stamp.file] = item }
        var renamed: [(Int64, String)] = []
        new.removeAll { file in
            guard let item = gone[file.file], item.stamp.size == file.size, item.stamp.modified == file.modified else { return false }
            renamed.append((item.id, file.path))
            unseen[item.stamp.path] = nil
            gone[file.file] = nil
            return true
        }
        let hasErased = !unseen.isEmpty || !changed.isEmpty
        guard !new.isEmpty || !renamed.isEmpty || hasErased else { return (false, false) }

        try erase(unseen.count + changed.count) {
            for item in unseen.values { try database.run("DELETE FROM shot WHERE id = ?1", .integer(item.id)) }
            for (item, _) in changed { try database.run("DELETE FROM reading WHERE shot = ?1", .integer(item.id)) }
        }
        // 서로 이름을 물려받은 경우에도 겹치지 않게 두 번에 나눠 바꾼다. 파일 이름에는 /가 들어갈 수 없으므로 진짜 이름과 겹치지 않는다.
        for (id, _) in renamed { try database.run("UPDATE shot SET path = ?2 WHERE id = ?1", .integer(id), .text("/\(id)")) }
        // 읽기 직전에 이름이 바뀌었으면 파일을 찾지 못해 포기했을 수 있다. 새 이름으로 다시 읽는다.
        for (id, path) in renamed {
            try database.run("UPDATE shot SET path = ?2, attempts = 0, state = CASE state WHEN 2 THEN 0 ELSE state END WHERE id = ?1", .integer(id), .text(path))
        }
        for (item, file) in changed {
            try database.run("""
                UPDATE shot SET file = ?2, size = ?3, modified = ?4, taken = ?5, state = ?6, attempts = 0, width = 0, height = 0 WHERE id = ?1
                """, .integer(item.id), .integer(file.file), .integer(file.size), .real(file.modified), .real(file.taken),
                .integer((file.isOnlyInCloud ? State.onlyInCloud : .waiting).rawValue))
        }
        for file in new {
            try database.run("""
                INSERT INTO shot(folder, path, file, size, modified, taken, state) VALUES(?1, ?2, ?3, ?4, ?5, ?6, ?7)
                """, .integer(folder), .text(file.path), .integer(file.file), .integer(file.size), .real(file.modified), .real(file.taken),
                .integer((file.isOnlyInCloud ? State.onlyInCloud : .waiting).rawValue))
        }
        return (true, hasErased)
    }

    // MARK: 읽을 것

    public struct Job: Sendable, Equatable {
        public let id: Int64
        public let folder: Int64
        /// 폴더의 자리.
        public let place: String
        public let url: URL
        public let modified: Double
    }

    /// 다음에 읽을 이미지. 최근 것부터 준다. 읽다가 앱이 죽어도 세 번이면 멈추도록, 주기 전에 횟수를 먼저 올린다.
    public func nextJob(skipping folders: Set<Int64> = []) throws -> Job? {
        try database.transaction {
            let job = try database.rows("""
                SELECT shot.id, folder.path, shot.path, shot.modified, folder.id FROM shot JOIN folder ON folder.id = shot.folder
                WHERE shot.state = 0 AND folder.id NOT IN (\(folders.map(String.init).sorted().joined(separator: ","))) ORDER BY shot.taken DESC LIMIT 1
                """) { row in
                Job(id: row.integer(0), folder: row.integer(4), place: row.text(1) ?? "",
                    url: URL(filePath: row.text(1) ?? "", directoryHint: .isDirectory).appending(path: row.text(2) ?? ""), modified: row.real(3))
            }.first
            if let job { try database.run("UPDATE shot SET attempts = attempts + 1, state = CASE WHEN attempts + 1 >= ?2 THEN 2 ELSE 0 END WHERE id = ?1", .integer(job.id), .integer(Int64(Self.maximumAttempts))) }
            return job
        }
    }

    public func save(_ reading: Reading, for job: Job) throws {
        let lines = reading.lines.map { TextLine(text: $0.text.precomposedStringWithCanonicalMapping.replacing("\n", with: " "), box: $0.box) }
        let text = lines.map(\.text).joined(separator: "\n")
        let boxes = String(decoding: try JSONEncoder().encode(lines.map { [$0.box.x, $0.box.y, $0.box.width, $0.box.height].map { $0.rounded() } }), as: UTF8.self)
        try database.transaction {
            let updated = try database.run("""
                UPDATE shot SET state = 1, attempts = 0, width = ?2, height = ?3, recipe = ?4 WHERE id = ?1 AND modified = ?5
                """, .integer(job.id), .integer(Int64(reading.width)), .integer(Int64(reading.height)), .integer(Int64(Self.recipe)), .real(job.modified))
            // 읽는 동안 파일이 지워졌거나 바뀌었으면 버린다.
            guard updated > 0 else { return }
            try database.run("DELETE FROM reading WHERE shot = ?1", .integer(job.id))
            try database.run("INSERT INTO reading(shot, text, boxes) VALUES(?1, ?2, ?3)", .integer(job.id), .text(text), .text(boxes))
            try database.run("INSERT INTO words(rowid, keys) VALUES(?1, ?2)", .integer(job.id), .text(Self.indexed(text)))
        }
    }

    /// 읽을 수 없는 파일이다. 파일이 바뀌기 전에는 다시 하지 않는다.
    public func giveUp(on job: Job) throws {
        try database.run("UPDATE shot SET state = 2 WHERE id = ?1 AND modified = ?2", .integer(job.id), .real(job.modified))
    }

    /// 이미지 탓이 아닌 까닭으로 못 읽었다. 세어 둔 횟수를 되돌리고 나중에 다시 한다.
    public func putBack(_ job: Job) throws {
        try database.run("UPDATE shot SET state = 0, attempts = max(attempts - 1, 0) WHERE id = ?1 AND modified = ?2", .integer(job.id), .real(job.modified))
    }

    /// 색인에 넣는 모양. 끝의 빈칸 두 개는 마지막 글쇠 한두 개도 세 글자로 찾을 수 있게 한다.
    static func indexed(_ text: String) -> String {
        String(scalars: SearchText(document: text).keys().scalars) + "  "
    }

    public func counts() throws -> LibraryCounts {
        var counts = LibraryCounts()
        for (state, count) in try database.rows("SELECT state, count(*) FROM shot GROUP BY state", [], { (State(rawValue: $0.integer(0)), Int($0.integer(1))) }) {
            switch state {
            case .waiting: counts.waiting = count
            case .read: counts.read = count
            case .failed: counts.failed = count
            case .onlyInCloud: counts.onlyInCloud = count
            case nil: break
            }
        }
        return counts
    }

    /// 읽은 글자와 폴더 설정을 모두 지운다. 폴더를 남기면 곧바로 다시 읽게 되어 지운 뜻이 없다.
    public func deleteEverything() throws {
        do {
            try database.transaction { try erase(.max) { try database.run("DELETE FROM folder") } }
            try clean()
        } catch let error as DatabaseError where error.isDamage {
            // 깨진 파일에서는 지울 수도 없다. 파일째 지우고 새로 만든다.
            guard let url else { throw error }
            database = try Database(path: ":memory:")
            Self.remove(at: url)
            database = try Self.open(url, waiting: waiting)
            needsCleaning = false
        }
        // 지웠다고 말해 놓고 파일에 남아 있으면 안 된다.
        if needsCleaning { throw DatabaseError(code: 5, message: "다른 프로그램이 색인을 쓰고 있어서 글자가 아직 파일에 남아 있습니다. 그 프로그램을 끄고 다시 지워 주세요.") }
    }

    /// 글쇠 색인에서 한 장씩 흔적 없이 지우면 한 장에 몇 ms씩 걸려서, 몇천 장이면 그동안 검색이 멈춘다.
    /// 많이 지울 때는 지웠다고 표시만 해 두고 색인을 처음부터 다시 짠다. 트랜잭션 안에서 부르고, 끝나면 `clean`을 부른다.
    /// `optimize`는 색인의 모양에 따라 아무 일도 하지 않을 때가 있다. 그러면 지운 글자의 조각이 표시만 붙은 채 남는다.
    private func erase(_ count: Int, _ body: () throws -> Void) throws {
        guard count > 100 else { return try body() }
        try database.execute("INSERT INTO words(words, rank) VALUES('secure-delete', 0)")
        try body()
        try database.execute("INSERT INTO words(words) VALUES('rebuild'); INSERT INTO words(words, rank) VALUES('secure-delete', 1)")
    }

    /// 지운 내용이 파일에 남지 않게 한다. 못 했으면 다음에 폴더를 훑을 때 다시 한다.
    private func clean() throws {
        needsCleaning = true
        needsCleaning = try !Self.clean(database)
    }

    /// SQLite는 지운 자리를 덮어쓰지만, 쪽을 나눌 때 옮기고 남은 사본은 덮어쓰지 않는다. 그래서 파일을 통째로 새로 쓴다. 1만 장에 0.1초쯤 걸린다.
    /// 다른 프로그램이 쓰는 중이거나 디스크가 꽉 찼으면 못 하고 false를 준다. 파일이 깨졌으면 오류를 낸다.
    private static func clean(_ database: Database) throws -> Bool {
        do {
            try database.execute("VACUUM")
            // WAL 파일의 내용을 본 파일로 옮기고 비운다.
            return try database.rows("PRAGMA wal_checkpoint(TRUNCATE)") { $0.integer(0) == 0 }.first ?? false
        } catch let error as DatabaseError where !error.isDamage { return false }
    }

    // MARK: 검색

    /// 검색어가 비었거나 글쇠 하나뿐이면 최근 스크린샷을 준다.
    public func search(_ text: String, correctingTypos: Bool = true, limit: Int = 50) throws -> SearchResults {
        let text = String(text.prefix(Self.longestQuery))
        var output = SearchResults()
        if Query(text).isTooShort {
            let ids = try database.rows("SELECT id FROM shot WHERE state != 3 ORDER BY taken DESC LIMIT ?1", [.integer(Int64(limit))]) { $0.integer(0) }
            output.results = try ids.compactMap { try shot($0).map { SearchResult(shot: $0, highlights: []) } }
            return output
        }
        var finder = Finder(database: database)
        finder.limit = limit
        finder.correctsTypos = correctingTypos
        let found = try finder.find(text)
        output.results = try found.ids.compactMap { id in
            try shot(id).map { SearchResult(shot: $0, highlights: Highlighter.highlights(of: found.words, phrase: SearchText(found.reading).keys().scalars, in: $0.lines)) }
        }
        output.kind = found.kind
        output.missing = found.missing
        if found.kind == .otherLayout || found.kind == .corrected { output.reading = found.reading }
        return output
    }

    private func shot(_ id: Int64) throws -> Shot? {
        try database.rows("""
            SELECT shot.id, folder.path, shot.path, shot.taken, shot.width, shot.height, reading.text, reading.boxes, shot.state
            FROM shot JOIN folder ON folder.id = shot.folder LEFT JOIN reading ON reading.shot = shot.id WHERE shot.id = ?1
            """, [.integer(id)]) { row in
            let texts = (row.text(6) ?? "").split(separator: "\n", omittingEmptySubsequences: false).map(String.init)
            let boxes = (try? JSONDecoder().decode([[Double]].self, from: Data((row.text(7) ?? "[]").utf8))) ?? []
            let lines = zip(texts, boxes).map { text, box in
                TextLine(text: text, box: box.count == 4 ? Box(x: box[0], y: box[1], width: box[2], height: box[3]) : Box(x: 0, y: 0, width: 0, height: 0))
            }
            return Shot(id: row.integer(0),
                        url: URL(filePath: row.text(1) ?? "", directoryHint: .isDirectory).appending(path: row.text(2) ?? ""),
                        taken: Date(timeIntervalSince1970: row.real(3)),
                        width: Int(row.integer(4)), height: Int(row.integer(5)), lines: lines, isUnreadable: State(rawValue: row.integer(8)) == .failed)
        }.first
    }
}
