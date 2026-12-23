import Foundation

/// 검색어가 원문의 어디에 맞았는지 찾는다. 색인과 같은 방식(빈칸 없는 글쇠)으로 비교해서,
/// 띄어쓰기가 다르거나 줄이 바뀐 단어도 표시한다.
enum Highlighter {
    /// `phrase`는 검색어 전체를 이어 붙인 것이다. 그대로 있으면 그것만 표시한다.
    /// 단어마다 표시하면 "아이폰 5"의 5를 시계와 가격에도 칠하고, 목록에도 그 줄이 먼저 나온다.
    static func highlights(of words: [[Unicode.Scalar]], phrase: [Unicode.Scalar] = [], in lines: [TextLine], limit: Int = 200) -> [Highlight] {
        guard words.contains(where: { !$0.isEmpty }), !lines.isEmpty else { return [] }
        let text = lines.map(\.text).joined(separator: "\n")
        let scalars = Array(text.unicodeScalars)
        let prepared = SearchText(document: text).keys()
        // 긴 단어부터 표시한다. 흔한 "이"가 몫을 먼저 다 쓰면 정작 "사진"이 표시되지 않는다.
        let words = words.count > 1 && prepared.scalars.contains(part: phrase) ? [phrase]
            : Set(words.filter { $0.count > 1 || words.count == 1 }).sorted { ($1.count, String(scalars: $0)) < ($0.count, String(scalars: $1)) }

        var marked = [Bool](repeating: false, count: scalars.count)
        var found = 0
        for word in words {
            var start = 0
            while found < limit, let range = prepared.scalars.firstRange(of: word, from: start) {
                // 덧붙인 번호 앞의 빈칸은 원문에 자리가 없다.
                let places = range.map { Int(prepared.origin[$0]) }.filter(marked.indices.contains)
                // 줄이 바뀐 곳까지 칠하지 않도록 실제로 맞은 글자만 표시한다.
                for place in places { marked[place] = true }
                if let first = places.first, let last = places.last, first < last {
                    for place in first...last where [" ", "-", ",", "."].contains(scalars[place]) { marked[place] = true }
                }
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
