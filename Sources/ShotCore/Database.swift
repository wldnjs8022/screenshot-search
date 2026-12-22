import Foundation
import SQLite3

public struct DatabaseError: LocalizedError, CustomStringConvertible {
    public let code: Int32
    public let message: String
    public var description: String { "SQLite \(code): \(message)" }
    public var errorDescription: String? { description }

    /// 파일이 깨졌다.
    var isDamage: Bool { [SQLITE_CORRUPT, SQLITE_NOTADB].contains(code & 0xFF) }
    /// 이 파일로는 더 할 수 있는 것이 없다. 깨졌거나, 모양이 다르거나, 더 새로운 앱이 만들었다.
    /// 디스크가 꽉 찼거나 다른 프로그램이 쓰는 중일 때는 색인이 멀쩡하므로 여기에 들지 않는다.
    public var isHopeless: Bool { isDamage || code == SQLITE_ERROR || code == Self.newerApp }
    static let newerApp: Int32 = -1
}

/// macOS에 들어 있는 SQLite를 얇게 감싼 것. 한 번에 한 곳에서만 쓴다(`Library`가 지킨다).
final class Database {
    private var handle: OpaquePointer?
    private var statements: [String: Statement] = [:]

    init(path: String, waiting: Int32 = 5_000) throws {
        let flags = SQLITE_OPEN_READWRITE | SQLITE_OPEN_CREATE | SQLITE_OPEN_NOMUTEX
        guard sqlite3_open_v2(path, &handle, flags, nil) == SQLITE_OK else {
            let error = failure()
            sqlite3_close_v2(handle)
            handle = nil
            throw error
        }
        sqlite3_busy_timeout(handle, waiting)
    }

    deinit {
        statements.removeAll()
        sqlite3_close_v2(handle)
    }

    func execute(_ sql: String) throws {
        guard sqlite3_exec(handle, sql, nil, nil, nil) == SQLITE_OK else { throw failure() }
    }

    /// 같은 문장은 한 번만 준비하고 다시 쓴다.
    func statement(_ sql: String) throws -> Statement {
        if let ready = statements[sql] { ready.reset(); return ready }
        var pointer: OpaquePointer?
        guard sqlite3_prepare_v3(handle, sql, -1, UInt32(SQLITE_PREPARE_PERSISTENT), &pointer, nil) == SQLITE_OK, let pointer else { throw failure() }
        let new = Statement(pointer, owner: self)
        statements[sql] = new
        return new
    }

    @discardableResult
    func run(_ sql: String, _ values: Value...) throws -> Int {
        let statement = try statement(sql)
        try statement.bind(values)
        while try statement.step() {}
        statement.reset()
        return Int(sqlite3_changes64(handle))
    }

    func rows<T>(_ sql: String, _ values: [Value] = [], _ read: (Statement) throws -> T) throws -> [T] {
        let statement = try statement(sql)
        try statement.bind(values)
        defer { statement.reset() }
        var result: [T] = []
        while try statement.step() { result.append(try read(statement)) }
        return result
    }

    @discardableResult
    func transaction<T>(_ body: () throws -> T) throws -> T {
        try execute("BEGIN IMMEDIATE")
        do {
            let result = try body()
            try execute("COMMIT")
            return result
        } catch {
            try? execute("ROLLBACK")
            throw error
        }
    }

    fileprivate func failure() -> DatabaseError {
        DatabaseError(code: sqlite3_extended_errcode(handle), message: String(cString: sqlite3_errmsg(handle)))
    }
}

enum Value {
    case integer(Int64)
    case real(Double)
    case text(String)
}

final class Statement {
    private let pointer: OpaquePointer
    private unowned let owner: Database
    private static let copied = unsafeBitCast(-1, to: sqlite3_destructor_type.self)

    fileprivate init(_ pointer: OpaquePointer, owner: Database) {
        self.pointer = pointer
        self.owner = owner
    }

    deinit { sqlite3_finalize(pointer) }

    func bind(_ values: [Value]) throws {
        for (index, value) in values.enumerated() {
            let position = Int32(index + 1)
            let status = switch value {
            case .integer(let number): sqlite3_bind_int64(pointer, position, number)
            case .real(let number): sqlite3_bind_double(pointer, position, number)
            case .text(let text): sqlite3_bind_text(pointer, position, text, -1, Self.copied)
            }
            guard status == SQLITE_OK else { throw owner.failure() }
        }
    }

    /// 다음 줄이 있으면 true.
    func step() throws -> Bool {
        switch sqlite3_step(pointer) {
        case SQLITE_ROW: return true
        case SQLITE_DONE: return false
        default:
            let error = owner.failure()
            reset()
            throw error
        }
    }

    func reset() {
        sqlite3_reset(pointer)
        sqlite3_clear_bindings(pointer)
    }

    func integer(_ column: Int32) -> Int64 { sqlite3_column_int64(pointer, column) }
    func real(_ column: Int32) -> Double { sqlite3_column_double(pointer, column) }
    func text(_ column: Int32) -> String? { sqlite3_column_text(pointer, column).map { String(cString: $0) } }
}
