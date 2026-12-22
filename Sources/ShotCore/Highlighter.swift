import Foundation

/// 검색어가 원문의 어디에 맞았는지 찾는다. 색인과 같은 방식(빈칸 없는 글쇠)으로 비교해서,
/// 띄어쓰기가 다르거나 줄이 바뀐 단어도 표시한다.
enum Highlighter {
    static func highlights(of words: [[Unicode.Scalar]], in lines: [TextLine], limit: Int = 200) -> [Highlight] {
        let words = Set(words.filter { !$0.isEmpty })
        guard !words.isEmpty, !lines.isEmpty else { return [] }
        let text = lines.map(\.text).joined(separator: "\n")
        let scalars = Array(text.unicodeScalars)
        let prepared = SearchText(text, spaces: .droppedNextToHangul).keys()

        var marked = [Bool](repeating: false, count: scalars.count)
        var found = 0
        for word in words {
            var start = 0
            while found < limit, let range = prepared.scalars.firstRange(of: word, from: start) {
                let first = Int(prepared.origin[range.lowerBound]), last = Int(prepared.origin[range.upperBound - 1])
                // 줄이 바뀐 곳까지 칠하지 않도록 실제로 맞은 글자만 표시한다.
                for position in range { marked[Int(prepared.origin[position])] = true }
                if first < last { for position in first...last where scalars[position] == " " { marked[position] = true } }
                found += 1
                start = range.upperBound
            }
        }

        var result: [Highlight] = []
        var offset = 0
        for (number, line) in lines.enumerated() {
            let view = line.text.unicodeScalars
            var index = view.startIndex
            var opened: String.Index?
            for position in 0..<view.count {
                let isMarked = marked[offset + position]
                if isMarked, opened == nil { opened = index }
                if !isMarked, let start = opened { result.append(Highlight(line: number, range: start..<index)); opened = nil }
                index = view.index(after: index)
            }
            if let start = opened { result.append(Highlight(line: number, range: start..<view.endIndex)) }
            offset += view.count + 1
        }
        return result
    }
}
