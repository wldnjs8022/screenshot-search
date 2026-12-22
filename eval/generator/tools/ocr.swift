// Reads every image with Vision and writes ocr-default.jsonl.
// Settings: VNRecognizeTextRequest, accurate, ["ko-KR", "en-US"], language correction on, everything else default.
// Build: swiftc -O tools/ocr.swift -o ocr      Run: ocr <eval folder>
// Lines keep the order in which Vision returns them. box = x, y, width, height in image pixels from the top left.
import Foundation
import ImageIO
import Vision

let root = URL(fileURLWithPath: CommandLine.arguments[1])
let docs = try String(contentsOf: root.appendingPathComponent("docs.jsonl"), encoding: .utf8).split(separator: "\n")
var out = "", times: [Double] = [], count = 0, revision = 0
for line in docs {
    let d = try JSONSerialization.jsonObject(with: Data(line.utf8)) as! [String: Any]
    let id = d["id"] as! String, file = d["file"] as! String
    try autoreleasepool {
        guard let src = CGImageSourceCreateWithURL(root.appendingPathComponent(file) as CFURL, nil), let img = CGImageSourceCreateImageAtIndex(src, 0, nil) else { fatalError("cannot read \(file)") }
        let req = VNRecognizeTextRequest()
        req.recognitionLevel = .accurate
        req.recognitionLanguages = ["ko-KR", "en-US"]
        req.usesLanguageCorrection = true
        revision = req.revision
        let start = Date()
        try VNImageRequestHandler(cgImage: img, options: [:]).perform([req])
        times.append(Date().timeIntervalSince(start) * 1000)
        let w = Double(img.width), h = Double(img.height)
        let lines: [[String: Any]] = (req.results ?? []).compactMap { o in
            guard let c = o.topCandidates(1).first else { return nil }
            let b = o.boundingBox
            return ["text": c.string, "confidence": (Double(c.confidence) * 1000).rounded() / 1000,
                    "box": [b.minX * w, (1 - b.maxY) * h, b.width * w, b.height * h].map { Int($0.rounded()) }]
        }
        count += lines.count
        let row: [String: Any] = ["id": id, "text": lines.map { $0["text"] as! String }.joined(separator: "\n"), "lines": lines]
        out += String(data: try JSONSerialization.data(withJSONObject: row, options: [.sortedKeys, .withoutEscapingSlashes]), encoding: .utf8)! + "\n"
    }
}
try out.write(to: root.appendingPathComponent("ocr-default.jsonl"), atomically: true, encoding: .utf8)
let s = times.sorted()
print("images \(times.count), lines \(count), revision \(revision)")
print(String(format: "ms per image: first %.0f, median %.0f, mean %.0f, max %.0f, total %.1f s", times[0], s[s.count / 2], s.reduce(0, +) / Double(s.count), s.last!, s.reduce(0, +) / 1000))
