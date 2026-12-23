import CoreGraphics
import CoreText
import Foundation
import ImageIO
import Vision

/// 이미지에서 글자를 읽는다.
///
/// Vision은 드물게 프로세스째 죽는다. 그래서 앱은 이것을 직접 부르지 않고, 따로 띄운 프로세스(`Worker`)에서 돌린다.
public enum TextReader {
    public enum Failure: String, Error, Codable {
        /// 이미지가 아니거나, 이 파일만 열 권한이 없거나, 너무 크다. 다시 해 봐도 같다.
        case notAnImage, tooLarge
        case outOfMemory, couldNotRecognize
        /// 파일을 열거나 끝까지 읽지 못했다. 이름이 바뀌었거나, 디스크가 빠졌거나, 네트워크가 끊겼을 수 있다.
        case couldNotOpen
        /// macOS가 이 폴더를 읽게 해 주지 않았다. 파일 탓이 아니다.
        case notPermitted
    }

    private static let maximumPixels = 200_000_000, maximumBytes = 1_000_000_000

    /// 큰 이미지는 여러 조각으로 읽는다. `progress`는 파일이나 이미지를 한 조각 읽을 때마다 부른다.
    public static func read(_ url: URL, progress: () -> Void = {}) throws -> Reading {
        let (image, scale) = try load(contents(of: url.path(percentEncoded: false), progress))
        let side = Int(1280 * scale), overlap = Int(80 * scale)
        var pieces: [[TextLine]] = []
        for rows in cuts(image.height, side: side, overlap: overlap) {
            for columns in cuts(image.width, side: side, overlap: overlap) {
                let lines = try recognize(copy(image, columns: columns, rows: rows))
                progress()
                pieces.append(lines.map { line in
                    var line = line
                    line.box.x += Double(columns.lowerBound)
                    line.box.y += Double(rows.lowerBound)
                    return line
                })
            }
        }
        return Reading(width: image.width, height: image.height, lines: merge(pieces))
    }

    /// 한 번 연 파일에서 끝까지 읽는다. 주소를 넘기면 ImageIO가 그림을 풀 때 다시 여는데, 그 사이에 이름이 바뀌었으면 오류 없이 빈 그림을 준다.
    /// 그러면 글자가 없는 이미지로 적히고 다시는 읽지 않는다. 스크린샷이 생기자마자 이름을 바꾸는 프로그램이 있다.
    /// 다 읽으면 닫는다. 글자를 찾는 동안 열어 두면 외장 디스크를 꺼낼 수 없다.
    private static func contents(of path: String, _ progress: () -> Void) throws -> Data {
        let file = open(path, O_RDONLY)
        var info = stat()
        guard file >= 0 else {
            let reason = errno
            if reason == EPERM { throw Failure.notPermitted }
            throw reason == EACCES && lstat(path, &info) == 0 ? Failure.notAnImage : .couldNotOpen
        }
        defer { close(file) }
        guard fstat(file, &info) == 0 else { throw Failure.couldNotOpen }
        guard info.st_size <= maximumBytes else { throw Failure.tooLarge }
        var data = Data(capacity: Int(info.st_size)), part = [UInt8](repeating: 0, count: 1 << 18)
        while true {
            let count = Darwin.read(file, &part, part.count)
            if count < 0, errno == EINTR { continue }
            guard count >= 0 else { throw Failure.couldNotOpen }
            if count == 0 { return data }
            data.append(contentsOf: part[..<count])
            // 느린 네트워크 폴더에서는 한 장을 가져오는 데 몇 분이 걸릴 수 있다. 조금씩이라도 오면 멈춘 것이 아니다.
            progress()
        }
    }

    /// 글자가 적힌 그림을 읽어 본다. 이것도 안 되면 이미지 탓이 아니라 Vision이 일을 못 하는 것이다.
    /// 빈 그림으로는 모른다. 글자를 찾은 뒤에야 불러오는 모델이 있어서, 그것을 못 불러와도 빈 그림은 잘 읽힌다.
    static func readSample() throws -> Reading {
        let context = CGContext(data: nil, width: 480, height: 80, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpaceCreateDeviceRGB(),
                                bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)
        guard let context, let font = CTFontCreateUIFontForLanguage(.system, 40, nil),
              let words = CFAttributedStringCreate(nil, "가나다 ABC 123" as CFString, [kCTFontAttributeName: font] as CFDictionary)
        else { throw Failure.outOfMemory }
        context.setFillColor(CGColor(gray: 1, alpha: 1))
        context.fill(CGRect(x: 0, y: 0, width: 480, height: 80))
        context.textPosition = CGPoint(x: 20, y: 25)
        CTLineDraw(CTLineCreateWithAttributedString(words), context)
        guard let sample = context.makeImage() else { throw Failure.outOfMemory }
        let lines = try recognize(sample)
        guard !lines.isEmpty else { throw Failure.couldNotRecognize }
        return Reading(width: 480, height: 80, lines: lines)
    }

    /// 이미지와, 화면 1포인트가 몇 픽셀인지.
    private static func load(_ data: Data) throws -> (CGImage, scale: Double) {
        guard let source = CGImageSourceCreateWithData(data as CFData, [kCGImageSourceShouldCache: false] as CFDictionary),
              let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any],
              let width = properties[kCGImagePropertyPixelWidth] as? Int, let height = properties[kCGImagePropertyPixelHeight] as? Int,
              width > 0, height > 0
        else { throw Failure.notAnImage }
        guard width <= maximumPixels / height else { throw Failure.tooLarge }

        let image: CGImage?
        if (properties[kCGImagePropertyOrientation] as? Int ?? 1) == 1 {
            image = CGImageSourceCreateImageAtIndex(source, 0, [kCGImageSourceShouldCacheImmediately: true] as CFDictionary)
        } else {
            // 돌려서 저장된 사진은 바로 세운 크기 그대로 받는다.
            image = CGImageSourceCreateThumbnailAtIndex(source, 0, [
                kCGImageSourceCreateThumbnailFromImageAlways: true,
                kCGImageSourceCreateThumbnailWithTransform: true,
                kCGImageSourceThumbnailMaxPixelSize: max(width, height),
                kCGImageSourceShouldCacheImmediately: true,
            ] as CFDictionary)
        }
        guard let image else { throw Failure.notAnImage }
        let dotsPerInch = properties[kCGImagePropertyDPIWidth] as? Double ?? 90
        return (image, min(max(dotsPerInch / 72, 1), 2))
    }

    /// 큰 화면은 겹치게 잘라서 읽는다. 5120×2880을 통째로 읽으면 작은 글자를 많이 놓친다.
    static func cuts(_ length: Int, side: Int, overlap: Int) -> [Range<Int>] {
        guard length > side else { return [0..<length] }
        let count = Int((Double(length - overlap) / Double(side - overlap)).rounded(.up))
        let piece = (length + (count - 1) * overlap + count - 1) / count
        return (0..<count).map { number in
            let start = min(number * (piece - overlap), length - piece)
            return start..<(start + piece)
        }
    }

    /// 조각마다 따로 메모리를 잡아 복사한다. `CGImage.cropping(to:)`으로 자른 것을 그대로 넘기면 Vision이 죽는 크기가 있다.
    private static func copy(_ image: CGImage, columns: Range<Int>, rows: Range<Int>) throws -> CGImage {
        let place = CGRect(x: columns.lowerBound, y: rows.lowerBound, width: columns.count, height: rows.count)
        guard let space = CGColorSpace(name: CGColorSpace.sRGB),
              let context = CGContext(data: nil, width: columns.count, height: rows.count, bitsPerComponent: 8, bytesPerRow: 0,
                                      space: space, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue),
              let piece = image.cropping(to: place)
        else { throw Failure.outOfMemory }
        let whole = CGRect(x: 0, y: 0, width: columns.count, height: rows.count)
        // 투명한 배경에 적힌 글자는 검은색일 수도 흰색일 수도 있다. 회색 위에서는 둘 다 보인다.
        context.setFillColor(CGColor(gray: 0.5, alpha: 1))
        context.fill(whole)
        context.interpolationQuality = .none
        context.draw(piece, in: whole)
        guard let copied = context.makeImage() else { throw Failure.outOfMemory }
        return copied
    }

    /// 언어를 정해 놓고 한 번, 자동으로 알아내게 하고 한 번 읽어서 합친다.
    ///
    /// 자동만 쓰면 넓은 화면에 떨어져 있는 짧은 한글을 한자로 읽거나 빠뜨리고, 한국어로 정해 놓으면 영어를 더 자주 틀린다.
    private static func recognize(_ image: CGImage) throws -> [TextLine] {
        let fixed = request(detectingLanguage: false), detecting = request(detectingLanguage: true)
        try VNImageRequestHandler(cgImage: image).perform([fixed, detecting])
        return combine(fixed: lines(of: fixed, in: image), detected: lines(of: detecting, in: image))
    }

    private static func request(detectingLanguage: Bool) -> VNRecognizeTextRequest {
        let request = VNRecognizeTextRequest()
        request.revision = VNRecognizeTextRequestRevision3
        request.recognitionLevel = .accurate
        request.recognitionLanguages = ["ko-KR", "en-US"]
        request.automaticallyDetectsLanguage = detectingLanguage
        // 고쳐 읽기를 켜면 코드나 주문번호처럼 사전에 없는 말을 다른 단어로 바꾼다.
        request.usesLanguageCorrection = false
        request.minimumTextHeight = 0
        return request
    }

    private static func lines(of request: VNRecognizeTextRequest, in image: CGImage) -> [TextLine] {
        let width = Double(image.width), height = Double(image.height)
        return (request.results ?? []).compactMap { observation in
            guard let text = observation.topCandidates(1).first?.string, !text.isEmpty else { return nil }
            let box = observation.boundingBox
            return TextLine(text: latin(text), box: Box(x: box.minX * width, y: (1 - box.maxY) * height, width: box.width * width, height: box.height * height))
        }
    }

    /// 언어를 알아서 정하게 하면 ATP를 모양이 같은 러시아 글자로 읽을 때가 있다. 그대로 두면 검색되지 않고, 복사한 명령도 듣지 않는다.
    /// 진짜 러시아어에는 로마자와 닮지 않은 글자가 섞여 있으므로 그런 줄은 건드리지 않는다.
    static func latin(_ text: String) -> String {
        let russian = text.unicodeScalars.filter { (0x0400...0x04FF).contains($0.value) }
        guard !russian.isEmpty, russian.allSatisfy({ lookalikes[$0] != nil }) else { return text }
        return String(scalars: text.unicodeScalars.map { lookalikes[$0] ?? $0 })
    }
    private static let lookalikes = Dictionary(uniqueKeysWithValues: zip("АВЕКМНОРСТУХаеорстух".unicodeScalars, "ABEKMHOPCTYXaeopctyx".unicodeScalars))

    /// 같은 줄이면 한글은 언어를 정해 놓은 쪽을, 나머지는 자동 쪽을 믿는다. 한쪽에만 있는 줄은 살린다.
    static func combine(fixed: [TextLine], detected: [TextLine]) -> [TextLine] {
        func hangul(_ text: String) -> [Unicode.Scalar] { text.unicodeScalars.filter(Hangul.isHangul) }
        func hasKana(_ text: String) -> Bool { text.unicodeScalars.contains { (0x3040...0x30FF).contains($0.value) } }
        var rest = detected
        var result = fixed.map { line in
            guard let place = rest.firstIndex(where: { $0.box.overlap(with: line.box) > 0.5 }) else { return line }
            let other = rest.remove(at: place)
            return hangul(other.text) == hangul(line.text) || hasKana(other.text) ? other : line
        }
        result += rest.filter { other in
            !fixed.contains { $0.box.sharedArea(with: other.box) > 0.3 * min($0.box.area, other.box.area) }
        }
        return result
    }

    /// 겹친 곳에서 두 번 읽힌 줄을 하나로 줄인다. 잘려서 짧게 읽힌 쪽을 버린다.
    static func merge(_ pieces: [[TextLine]]) -> [TextLine] {
        guard pieces.count > 1 else { return pieces.first ?? [] }
        struct Item { let line: TextLine; let piece: Int; let letters: String }
        let items = pieces.enumerated().flatMap { number, lines in
            lines.map { Item(line: $0, piece: number, letters: String($0.text.lowercased().filter { $0.isLetter || $0.isNumber })) }
        }
        var kept = [Bool](repeating: true, count: items.count)
        for first in items.indices {
            for second in items.indices where first != second && kept[first] && kept[second] && items[first].piece != items[second].piece {
                let (a, b) = (items[first], items[second])
                guard a.line.box.sharedArea(with: b.line.box) > 0.6 * a.line.box.width * a.line.box.height else { continue }
                let isShorter = b.letters.count > a.letters.count || (b.letters.count == a.letters.count && second < first)
                if isShorter, b.letters.contains(a.letters) || b.line.box.width > a.line.box.width * 1.05 { kept[first] = false }
            }
        }
        return items.indices.filter { kept[$0] }.map { items[$0].line }.sorted { ($0.box.y, $0.box.x) < ($1.box.y, $1.box.x) }
    }
}

extension Box {
    var area: Double { width * height }

    /// 겹친 넓이를 둘을 합친 넓이로 나눈 것. 똑같으면 1.
    func overlap(with other: Box) -> Double {
        let shared = sharedArea(with: other)
        return shared > 0 ? shared / (area + other.area - shared) : 0
    }

    func sharedArea(with other: Box) -> Double {
        let width = min(maxX, other.maxX) - max(x, other.x), height = min(maxY, other.maxY) - max(y, other.y)
        return width > 0 && height > 0 ? width * height : 0
    }
}
