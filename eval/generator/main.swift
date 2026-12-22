import AppKit

// usage: gen <eval folder> [key ...]      renders all (or the named) images and rewrites docs.jsonl
let args = CommandLine.arguments
guard args.count >= 2 else { print("usage: gen <eval folder> [key ...]"); exit(2) }
let root = URL(fileURLWithPath: args[1], isDirectory: true)
let only = Set(args.dropFirst(2))

struct Doc {
    var key: String, w: CGFloat, h: CGFloat
    var category: String, language: String, theme: String, notes: String
    var draw: (Canvas) -> Void
}

let known = Dictionary(uniqueKeysWithValues: allDocs.map { ($0.key, $0) })
precondition(known.count == allDocs.count, "duplicate key")
for d in allDocs where !imageOrder.contains(d.key) { print("not in order list: \(d.key)"); exit(1) }

struct Row: Encodable {
    var id: String, file: String, lines: [String], category: String, language: String, theme: String, notes: String
    var blocks: [String], width_pt: Int, height_pt: Int
}
let enc = JSONEncoder()
enc.outputFormatting = [.withoutEscapingSlashes, .sortedKeys]

var out = ""
var made: [String] = [], changed: [String] = [], same = 0, missing: [String] = [], warned = 0
for (i, key) in imageOrder.enumerated() {
    let id = String(format: "img-%03d", i + 1)
    guard let d = known[key] else { missing.append(key); continue }
    autoreleasepool {
        let c = Canvas(key, d.w, d.h)
        d.draw(c)
        for w in c.warnings { print("  [\(id) \(key)] \(w)"); warned += 1 }
        if only.isEmpty || only.contains(key) {
            switch try! c.write(to: root.appendingPathComponent("images/\(id).png")) {
            case .new: made.append(id)
            case .changed: changed.append(id)
            case .same: same += 1
            }
        }
        let row = Row(id: id, file: "images/\(id).png", lines: c.drawn.map(\.text), category: d.category, language: d.language,
                      theme: d.theme, notes: d.notes, blocks: c.blocks, width_pt: Int(d.w), height_pt: Int(d.h))
        out += String(decoding: try! enc.encode(row), as: UTF8.self) + "\n"
    }
}
try! out.write(to: root.appendingPathComponent("docs.jsonl"), atomically: true, encoding: .utf8)
print("new \(made.count), changed \(changed.count) \(changed), same \(same), warnings \(warned), keys without a drawing: \(missing.count)")
