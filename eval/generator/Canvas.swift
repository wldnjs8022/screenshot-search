import AppKit
import CoreText
import ImageIO
import UniformTypeIdentifiers

// MARK: - Colour and font helpers

func hex(_ v: UInt32, _ a: CGFloat = 1) -> NSColor {
    NSColor(srgbRed: CGFloat((v >> 16) & 255) / 255,
            green: CGFloat((v >> 8) & 255) / 255,
            blue: CGFloat(v & 255) / 255, alpha: a)
}

enum Face { case sys, mono, menlo, serif, round, neo, myungjo, gothic, helv, avenir, courier, times, hand }
enum Align { case left, center, right }
/// word = keep Korean words whole (word-break: keep-all). char = break between any two syllables (browser default).
enum Wrap { case word, char }

func makeFont(_ face: Face, _ size: CGFloat, _ weight: NSFont.Weight) -> NSFont {
    let base = NSFont.systemFont(ofSize: size, weight: weight)
    let bold = weight.rawValue >= NSFont.Weight.semibold.rawValue
    func named(_ n: String) -> NSFont { NSFont(name: n, size: size) ?? base }
    switch face {
    case .sys: return base
    case .mono: return NSFont.monospacedSystemFont(ofSize: size, weight: weight)
    case .menlo: return named(bold ? "Menlo-Bold" : "Menlo-Regular")
    case .serif, .round:
        let design: NSFontDescriptor.SystemDesign = face == .round ? .rounded : .serif
        if let d = base.fontDescriptor.withDesign(design), let f = NSFont(descriptor: d, size: size) { return f }
        return base
    case .neo:
        if weight.rawValue >= NSFont.Weight.bold.rawValue { return named("AppleSDGothicNeo-Bold") }
        if weight.rawValue >= NSFont.Weight.semibold.rawValue { return named("AppleSDGothicNeo-SemiBold") }
        if weight.rawValue >= NSFont.Weight.medium.rawValue { return named("AppleSDGothicNeo-Medium") }
        if weight.rawValue <= NSFont.Weight.light.rawValue { return named("AppleSDGothicNeo-Light") }
        return named("AppleSDGothicNeo-Regular")
    case .myungjo: return named("AppleMyungjo")
    case .gothic: return named("AppleGothic")
    case .helv: return named(bold ? "HelveticaNeue-Bold" : "HelveticaNeue")
    case .avenir: return named(bold ? "AvenirNext-DemiBold" : "AvenirNext-Regular")
    case .courier: return named(bold ? "CourierNewPS-BoldMT" : "CourierNewPSMT")
    case .times: return named(bold ? "Times-Bold" : "Times-Roman")
    case .hand: return named(bold ? "Noteworthy-Bold" : "Noteworthy-Light")
    }
}

struct Drawn { var text: String; var rect: CGRect }

/// Deterministic random numbers, so that every run draws the same picture.
struct Rng {
    var s: UInt64
    init(_ seed: UInt64) { s = seed &* 0x9E3779B97F4A7C15 | 1 }
    mutating func next() -> CGFloat {
        s ^= s << 13; s ^= s >> 7; s ^= s << 17
        return CGFloat(s % 100_000) / 100_000
    }
    mutating func range(_ a: CGFloat, _ b: CGFloat) -> CGFloat { a + (b - a) * next() }
}

// MARK: - Canvas

final class Canvas {
    let key: String
    let w: CGFloat, h: CGFloat
    let ctx: CGContext
    private(set) var drawn: [Drawn] = []     // one entry per visual line, in drawing order
    private(set) var blocks: [String] = []   // the same text before line wrapping
    private(set) var warnings: [String] = []

    init(_ key: String, _ w: CGFloat, _ h: CGFloat) {
        self.key = key; self.w = w; self.h = h
        ctx = CGContext(data: nil, width: Int(w * 2), height: Int(h * 2), bitsPerComponent: 8, bytesPerRow: 0,
                        space: CGColorSpace(name: CGColorSpace.sRGB)!,
                        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        ctx.scaleBy(x: 2, y: 2)
        ctx.translateBy(x: 0, y: h)
        ctx.scaleBy(x: 1, y: -1)
        ctx.setAllowsAntialiasing(true)
        NSGraphicsContext.current = NSGraphicsContext(cgContext: ctx, flipped: true)
    }

    // MARK: text

    private func attrs(_ size: CGFloat, _ color: NSColor, _ weight: NSFont.Weight, _ face: Face, _ track: CGFloat, _ strike: Bool) -> [NSAttributedString.Key: Any] {
        var a: [NSAttributedString.Key: Any] = [.font: makeFont(face, size, weight), .foregroundColor: color]
        if track != 0 { a[.kern] = track }
        if strike { a[.strikethroughStyle] = NSUnderlineStyle.single.rawValue }
        return a
    }

    func width(_ s: String, _ size: CGFloat, w weight: NSFont.Weight = .regular, f face: Face = .sys) -> CGFloat {
        ceil(NSAttributedString(string: s, attributes: attrs(size, .black, weight, face, 0, false)).size().width)
    }

    /// Draws text and records it. Returns the y just below the last line.
    @discardableResult
    func text(_ s: String, _ x: CGFloat, _ y: CGFloat, _ size: CGFloat = 13, _ color: NSColor = .black,
              w weight: NSFont.Weight = .regular, f face: Face = .sys, align: Align = .left,
              width maxW: CGFloat? = nil, lh: CGFloat = 1.42, wrap: Wrap = .word, one: Bool = false,
              track: CGFloat = 0, strike: Bool = false, record: Bool = true) -> CGFloat {
        let a = attrs(size, color, weight, face, track, strike)
        var cy = y
        let step = (size * lh).rounded()
        for para in s.components(separatedBy: "\n") {
            var visual: [String] = [para]
            if let mw = maxW, !one { visual = breakLines(para, a, mw, wrap) }
            for l in visual {
                let at = NSAttributedString(string: l, attributes: a)
                let sz = at.size()
                var dx = x
                switch align {
                case .left: break
                case .center: dx = maxW != nil ? x + (maxW! - sz.width) / 2 : x - sz.width / 2
                case .right: dx = maxW != nil ? x + maxW! - sz.width : x - sz.width
                }
                if let mw = maxW, sz.width > mw + 1 { warnings.append("WIDE \(Int(sz.width))>\(Int(mw)): \(l)") }
                let top = cy + (step - sz.height) / 2
                at.draw(at: CGPoint(x: dx, y: top))
                if record, !l.trimmingCharacters(in: .whitespaces).isEmpty {
                    note(l, CGRect(x: dx, y: cy + (step - size) / 2 + size * 0.05, width: sz.width, height: size * 0.95))
                }
                cy += step
            }
        }
        if record, !s.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { blocks.append(s.replacingOccurrences(of: "\n", with: " ")) }
        return cy
    }

    /// One line made of differently coloured pieces, recorded as a single line.
    @discardableResult
    func spans(_ parts: [(String, NSColor)], _ x: CGFloat, _ y: CGFloat, _ size: CGFloat, w weight: NSFont.Weight = .regular,
               f face: Face = .mono, lh: CGFloat = 1.5) -> CGFloat {
        let m = NSMutableAttributedString()
        for (s, c) in parts { m.append(NSAttributedString(string: s, attributes: attrs(size, c, weight, face, 0, false))) }
        let sz = m.size()
        let step = (size * lh).rounded()
        m.draw(at: CGPoint(x: x, y: y + (step - sz.height) / 2))
        let full = m.string
        let trimmed = full.trimmingCharacters(in: .whitespaces)
        if !trimmed.isEmpty {
            let lead = full.prefix { $0 == " " }.count
            let leadW = lead > 0 ? self.width(String(repeating: " ", count: lead), size, w: weight, f: face) : 0
            note(trimmed, CGRect(x: x + leadW, y: y + (step - size) / 2 + size * 0.05, width: sz.width - leadW, height: size * 0.95))
            blocks.append(trimmed)
        }
        return y + step
    }

    private func note(_ s: String, _ r: CGRect) {
        if r.minX < -0.5 || r.maxX > w + 0.5 || r.minY < -0.5 || r.maxY > h + 0.5 { warnings.append("OUTSIDE \(r.integral): \(s)") }
        for d in drawn {
            let i = d.rect.intersection(r)
            if !i.isNull, i.width > 1.5, i.height > 1.5 { warnings.append("OVERLAP '\(s)' with '\(d.text)'") }
        }
        drawn.append(Drawn(text: s, rect: r))
    }

    private func isHangul(_ c: Character) -> Bool {
        guard let u = c.unicodeScalars.first?.value else { return false }
        return (0xAC00...0xD7A3).contains(u) || (0x3130...0x318F).contains(u)
    }

    private func breakLines(_ s: String, _ a: [NSAttributedString.Key: Any], _ maxW: CGFloat, _ wrap: Wrap) -> [String] {
        func mw(_ t: String) -> CGFloat { NSAttributedString(string: t, attributes: a).size().width }
        var units: [String] = []
        let closing: Set<Character> = [".", ",", ")", "”", "’", "!", "?", "…", "%", ":", ";", "·", "\"", "'", "」"]
        let opening: Set<Character> = ["(", "“", "‘", "「"]
        var cur = ""
        for ch in s {
            if wrap == .char, isHangul(ch) {
                if let l = cur.last, !isHangul(l), l != " ", !opening.contains(l), !closing.contains(l) { units.append(cur); cur = "" }
                else if let l = cur.last, isHangul(l) || l == " " || closing.contains(l) { units.append(cur); cur = "" }
                cur.append(ch)
            } else if wrap == .char, let l = cur.last, isHangul(l), ch != " ", !closing.contains(ch) {
                units.append(cur); cur = String(ch)
            } else if let l = cur.last, l == " ", ch != " " {
                units.append(cur); cur = String(ch)
            } else { cur.append(ch) }
        }
        if !cur.isEmpty { units.append(cur) }
        var out: [String] = []
        var line = ""
        for u in units {
            let trial = line + u
            var t = trial
            while t.last == " " { t.removeLast() }
            if line.isEmpty || mw(t) <= maxW { line = trial } else {
                while line.last == " " { line.removeLast() }
                out.append(line)
                line = String(u.drop { $0 == " " })
            }
        }
        while line.last == " " { line.removeLast() }
        out.append(line)
        return out
    }

    // MARK: shapes

    /// Recorded text must stay visible: complain when a later opaque shape lands on it.
    private func covers(_ r: CGRect, _ c: NSColor?) {
        guard let c = c, c.alphaComponent > 0.85 else { return }
        for d in drawn {
            let i = d.rect.intersection(r)
            if !i.isNull, i.width > 2, i.height > 2 { warnings.append("COVERED '\(d.text)' by shape \(r.integral)") }
        }
    }

    func fill(_ c: NSColor) { rect(0, 0, w, h, c) }

    func rect(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ fill: NSColor? = nil, r: CGFloat = 0,
              stroke: NSColor? = nil, lw: CGFloat = 1, dash: [CGFloat] = [], shadow: CGFloat = 0) {
        covers(CGRect(x: x, y: y, width: w, height: h), fill)
        let p = CGPath(roundedRect: CGRect(x: x, y: y, width: w, height: h), cornerWidth: min(r, w / 2, h / 2), cornerHeight: min(r, w / 2, h / 2), transform: nil)
        ctx.saveGState()
        if shadow > 0 { ctx.setShadow(offset: CGSize(width: 0, height: -shadow / 3), blur: shadow, color: NSColor.black.withAlphaComponent(0.28).cgColor) }
        if let f = fill { ctx.addPath(p); ctx.setFillColor(f.cgColor); ctx.fillPath() }
        ctx.restoreGState()
        if let s = stroke {
            ctx.saveGState()
            ctx.addPath(p); ctx.setStrokeColor(s.cgColor); ctx.setLineWidth(lw)
            if !dash.isEmpty { ctx.setLineDash(phase: 0, lengths: dash) }
            ctx.strokePath(); ctx.restoreGState()
        }
    }

    func line(_ x1: CGFloat, _ y1: CGFloat, _ x2: CGFloat, _ y2: CGFloat, _ c: NSColor, _ lw: CGFloat = 1, dash: [CGFloat] = []) {
        ctx.saveGState()
        ctx.move(to: CGPoint(x: x1, y: y1)); ctx.addLine(to: CGPoint(x: x2, y: y2))
        ctx.setStrokeColor(c.cgColor); ctx.setLineWidth(lw)
        if !dash.isEmpty { ctx.setLineDash(phase: 0, lengths: dash) }
        ctx.strokePath(); ctx.restoreGState()
    }

    func circle(_ cx: CGFloat, _ cy: CGFloat, _ r: CGFloat, _ fill: NSColor? = nil, stroke: NSColor? = nil, lw: CGFloat = 1) {
        let e = CGRect(x: cx - r, y: cy - r, width: r * 2, height: r * 2)
        covers(e.insetBy(dx: r * 0.3, dy: r * 0.3), fill)
        if let f = fill { ctx.setFillColor(f.cgColor); ctx.fillEllipse(in: e) }
        if let s = stroke { ctx.setStrokeColor(s.cgColor); ctx.setLineWidth(lw); ctx.strokeEllipse(in: e) }
    }

    func ellipse(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ fill: NSColor) {
        covers(CGRect(x: x, y: y, width: w, height: h).insetBy(dx: w * 0.15, dy: h * 0.15), fill)
        ctx.setFillColor(fill.cgColor); ctx.fillEllipse(in: CGRect(x: x, y: y, width: w, height: h))
    }

    func poly(_ pts: [(CGFloat, CGFloat)], fill: NSColor? = nil, stroke: NSColor? = nil, lw: CGFloat = 1, close: Bool = true, smooth: Bool = false) {
        guard pts.count > 1 else { return }
        let p = CGMutablePath()
        let q = pts.map { CGPoint(x: $0.0, y: $0.1) }
        p.move(to: q[0])
        if smooth {
            for i in 1..<q.count {
                let p0 = q[max(0, i - 2)], p1 = q[i - 1], p2 = q[i], p3 = q[min(q.count - 1, i + 1)]
                let c1 = CGPoint(x: p1.x + (p2.x - p0.x) / 6, y: p1.y + (p2.y - p0.y) / 6)
                let c2 = CGPoint(x: p2.x - (p3.x - p1.x) / 6, y: p2.y - (p3.y - p1.y) / 6)
                p.addCurve(to: p2, control1: c1, control2: c2)
            }
        } else { for i in 1..<q.count { p.addLine(to: q[i]) } }
        if close { p.closeSubpath() }
        if let f = fill { ctx.addPath(p); ctx.setFillColor(f.cgColor); ctx.fillPath() }
        if let s = stroke {
            ctx.saveGState(); ctx.addPath(p); ctx.setStrokeColor(s.cgColor); ctx.setLineWidth(lw)
            ctx.setLineJoin(.round); ctx.setLineCap(.round); ctx.strokePath(); ctx.restoreGState()
        }
    }

    func arc(_ cx: CGFloat, _ cy: CGFloat, _ r: CGFloat, _ from: CGFloat, _ to: CGFloat, _ c: NSColor, _ lw: CGFloat) {
        ctx.saveGState()
        ctx.addArc(center: CGPoint(x: cx, y: cy), radius: r, startAngle: from, endAngle: to, clockwise: false)
        ctx.setStrokeColor(c.cgColor); ctx.setLineWidth(lw); ctx.strokePath(); ctx.restoreGState()
    }

    func gradient(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ colors: [NSColor], r: CGFloat = 0, horizontal: Bool = false) {
        covers(CGRect(x: x, y: y, width: w, height: h), colors.first)
        ctx.saveGState()
        ctx.addPath(CGPath(roundedRect: CGRect(x: x, y: y, width: w, height: h), cornerWidth: r, cornerHeight: r, transform: nil)); ctx.clip()
        let g = CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB)!, colors: colors.map { $0.cgColor } as CFArray, locations: nil)!
        ctx.drawLinearGradient(g, start: CGPoint(x: x, y: y), end: horizontal ? CGPoint(x: x + w, y: y) : CGPoint(x: x, y: y + h), options: [])
        ctx.restoreGState()
    }

    func clip(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, r: CGFloat = 0, _ body: () -> Void) {
        ctx.saveGState()
        ctx.addPath(CGPath(roundedRect: CGRect(x: x, y: y, width: w, height: h), cornerWidth: r, cornerHeight: r, transform: nil)); ctx.clip()
        body(); ctx.restoreGState()
    }

    func arrow(_ x1: CGFloat, _ y1: CGFloat, _ x2: CGFloat, _ y2: CGFloat, _ c: NSColor, _ lw: CGFloat = 1.5, head: CGFloat = 7) {
        line(x1, y1, x2, y2, c, lw)
        let a = atan2(y2 - y1, x2 - x1)
        poly([(x2, y2), (x2 - head * cos(a - 0.45), y2 - head * sin(a - 0.45)), (x2 - head * cos(a + 0.45), y2 - head * sin(a + 0.45))], fill: c)
    }

    func symbol(_ name: String, _ cx: CGFloat, _ cy: CGFloat, _ size: CGFloat, _ color: NSColor, w weight: NSFont.Weight = .regular, inner: NSColor? = nil) {
        let cfg = NSImage.SymbolConfiguration(pointSize: size, weight: weight).applying(.init(paletteColors: inner != nil ? [inner!, color] : [color]))
        guard let base = NSImage(systemSymbolName: name, accessibilityDescription: nil), let img = base.withSymbolConfiguration(cfg) else {
            warnings.append("NO SYMBOL \(name)"); return
        }
        let s = img.size
        img.draw(in: CGRect(x: cx - s.width / 2, y: cy - s.height / 2, width: s.width, height: s.height), from: .zero,
                 operation: .sourceOver, fraction: 1, respectFlipped: true, hints: nil)
    }

    // MARK: composed controls

    func lights(_ x: CGFloat, _ y: CGFloat) {
        circle(x, y, 6, hex(0xFF5F57)); circle(x + 20, y, 6, hex(0xFEBC2E)); circle(x + 40, y, 6, hex(0x28C840))
    }

    /// A window; returns the y where its content starts.
    @discardableResult
    func window(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ title: String, dark: Bool, bg: NSColor? = nil, bar: NSColor? = nil, shadow: CGFloat = 24, barH: CGFloat = 38) -> CGFloat {
        let body = bg ?? (dark ? hex(0x1E2025) : hex(0xFFFFFF))
        let b = bar ?? (dark ? hex(0x2B2E35) : hex(0xF1F1F3))
        rect(x, y, w, h, body, r: 10, shadow: shadow)
        clip(x, y, w, h, r: 10) { rect(x, y, w, barH, b); line(x, y + barH, x + w, y + barH, dark ? hex(0x000000, 0.5) : hex(0xD6D7DB)) }
        rect(x, y, w, h, nil, r: 10, stroke: dark ? hex(0xFFFFFF, 0.12) : hex(0x000000, 0.12), lw: 0.5)
        lights(x + 18, y + barH / 2)
        if !title.isEmpty { text(title, x + w / 2, y + barH / 2 - 9, 13, dark ? hex(0xD8DBE0) : hex(0x3A3C40), w: .semibold, align: .center) }
        return y + barH
    }

    /// Browser chrome over the whole width; returns the y where the page starts.
    func browser(_ tabs: [String], active: Int, url: String, dark: Bool = false) -> CGFloat {
        let strip = dark ? hex(0x202124) : hex(0xDEE1E6), on = dark ? hex(0x35363A) : hex(0xFFFFFF)
        let fg = dark ? hex(0xE8EAED) : hex(0x3C4043), dim = dark ? hex(0x9AA0A6) : hex(0x5F6368)
        rect(0, 0, w, 40, strip)
        lights(20, 20)
        var tx: CGFloat = 84
        let tw = min(210, (w - 130) / CGFloat(tabs.count))
        for (i, t) in tabs.enumerated() {
            if i == active { rect(tx, 7, tw, 40, on, r: 9) }
            circle(tx + 17, 23, 5, [hex(0x5B8DEF), hex(0xE0A030), hex(0x57A773), hex(0xB565A7)][i % 4])
            text(t, tx + 29, 14, 12, i == active ? fg : dim, width: tw - 48, one: true)
            symbol("xmark", tx + tw - 12, 23, 8, dim)
            tx += tw + 2
        }
        rect(0, 40, w, 42, on)
        symbol("chevron.left", 22, 61, 13, dim); symbol("chevron.right", 48, 61, 13, hex(dark ? 0x5F6368 : 0xBDC1C6)); symbol("arrow.clockwise", 76, 61, 12, dim)
        rect(98, 47, w - 170, 28, dark ? hex(0x202124) : hex(0xF1F3F4), r: 14)
        symbol("lock.fill", 114, 61, 9, dim)
        text(url, 126, 52, 12.5, fg)
        circle(w - 28, 61, 11, hex(0x7C9A92)); symbol("ellipsis", w - 55, 61, 12, dim)
        line(0, 82, w, 82, dark ? hex(0x4A4B4F) : hex(0xDADCE0))
        return 82
    }

    /// Phone status bar; returns the y below it.
    func phoneBar(_ time: String, _ c: NSColor) -> CGFloat {
        text(time, 34, 12, 15, c, w: .semibold)
        symbol("cellularbars", w - 84, 22, 12, c); symbol("wifi", w - 62, 22, 12, c); symbol("battery.75percent", w - 36, 22, 15, c)
        return 46
    }

    func button(_ s: String, _ x: CGFloat, _ y: CGFloat, _ bw: CGFloat, _ bh: CGFloat, _ bg: NSColor?, _ fg: NSColor, r: CGFloat = 6, size: CGFloat = 13,
                w weight: NSFont.Weight = .medium, stroke: NSColor? = nil, f: Face = .sys) {
        rect(x, y, bw, bh, bg, r: r, stroke: stroke)
        text(s, x, y + (bh - (size * 1.42).rounded()) / 2, size, fg, w: weight, f: f, align: .center, width: bw, one: true)
    }

    func toggle(_ x: CGFloat, _ y: CGFloat, _ on: Bool, _ tint: NSColor = hex(0x34C759), dark: Bool = false) {
        rect(x, y, 38, 22, on ? tint : (dark ? hex(0x4A4D55) : hex(0xD9DADF)), r: 11)
        circle(on ? x + 27 : x + 11, y + 11, 9, .white)
    }

    func avatar(_ cx: CGFloat, _ cy: CGFloat, _ r: CGFloat, _ c: NSColor, _ s: String = "") {
        circle(cx, cy, r, c)
        if s.isEmpty { symbol("person.fill", cx, cy, r * 0.95, hex(0xFFFFFF, 0.9)) }
        else { text(s, cx, cy - r * 0.72, r * 1.0, .white, w: .semibold, align: .center) }
    }

    /// Chat bubble; returns the y below it.
    func bubble(_ s: String, _ y: CGFloat, mine: Bool, bg: NSColor, fg: NSColor, size: CGFloat = 14, left: CGFloat = 16, right: CGFloat = 16,
                maxW: CGFloat = 260, time: String? = nil, timeColor: NSColor = hex(0x8A8F98), wrap: Wrap = .word, areaW: CGFloat? = nil, areaX: CGFloat = 0) -> CGFloat {
        let a = attrs(size, fg, .regular, .sys, 0, false)
        let ls = breakLines(s, a, maxW - 24, wrap)
        let tw = ceil(ls.map { NSAttributedString(string: $0, attributes: a).size().width }.max() ?? 0)
        let step = (size * 1.42).rounded()
        let bh = CGFloat(ls.count) * step + 16
        let total = areaW ?? w
        let bx = mine ? areaX + total - right - tw - 24 : areaX + left
        rect(bx, y, tw + 24, bh, bg, r: 14)
        text(s, bx + 12, y + 8, size, fg, width: tw + 2, wrap: wrap)
        if let t = time {
            if mine { text(t, bx - 6, y + bh - 17, 10.5, timeColor, align: .right) } else { text(t, bx + tw + 30, y + bh - 17, 10.5, timeColor) }
        }
        return y + bh
    }

    /// Simple table. Cells are checked against the column width.
    @discardableResult
    func table(_ x: CGFloat, _ y: CGFloat, _ cols: [CGFloat], _ rows: [[String]], rowH: CGFloat = 32, size: CGFloat = 13,
               fg: NSColor, head: NSColor, headBg: NSColor? = nil, grid: NSColor, vertical: Bool = false, align: [Align] = [],
               f: Face = .sys, zebra: NSColor? = nil, bold: Set<Int> = [], cellColor: ((Int, Int, String) -> NSColor?)? = nil) -> CGFloat {
        let total = cols.reduce(0, +)
        var cy = y
        for (ri, row) in rows.enumerated() {
            if ri == 0, let hb = headBg { rect(x, cy, total, rowH, hb) }
            if ri > 0, ri % 2 == 0, let z = zebra { rect(x, cy, total, rowH, z) }
            var cx = x
            for (ci, cell) in row.enumerated() where ci < cols.count {
                let al = ci < align.count ? align[ci] : .left
                let isHead = ri == 0 || bold.contains(ri)
                let color = cellColor?(ri, ci, cell) ?? (ri == 0 ? head : fg)
                if !cell.isEmpty {
                    text(cell, cx + 9, cy + (rowH - (size * 1.42).rounded()) / 2, size, color, w: isHead ? .semibold : .regular, f: f, align: al, width: cols[ci] - 18, one: true)
                }
                cx += cols[ci]
            }
            line(x, cy + rowH, x + total, cy + rowH, grid)
            cy += rowH
        }
        if vertical {
            var cx = x
            for cw in cols { line(cx, y, cx, cy, grid); cx += cw }
            line(cx, y, cx, cy, grid); line(x, y, x + total, y, grid)
        }
        return cy
    }

    /// QR-like square pattern (not a valid code).
    func qr(_ x: CGFloat, _ y: CGFloat, _ side: CGFloat, _ c: NSColor = .black, seed: UInt64) {
        let n = 29, u = side / CGFloat(n)
        var g = Rng(seed)
        for r in 0..<n {
            for k in 0..<n {
                let corner = (r < 8 && k < 8) || (r < 8 && k > n - 9) || (r > n - 9 && k < 8)
                if corner { _ = g.next(); continue }
                if g.next() > 0.52 { rect(x + CGFloat(k) * u, y + CGFloat(r) * u, u + 0.2, u + 0.2, c) }
            }
        }
        for (r, k) in [(0, 0), (0, n - 7), (n - 7, 0)] {
            let px = x + CGFloat(k) * u, py = y + CGFloat(r) * u
            rect(px, py, 7 * u, 7 * u, c); rect(px + u, py + u, 5 * u, 5 * u, .white); rect(px + 2 * u, py + 2 * u, 3 * u, 3 * u, c)
        }
    }

    // MARK: output

    enum Outcome { case new, changed, same }

    /// Writes the PNG only when its bytes differ, so that finished files keep their dates.
    func write(to url: URL) throws -> Outcome {
        let img = ctx.makeImage()!
        let data = NSMutableData()
        guard let d = CGImageDestinationCreateWithData(data as CFMutableData, UTType.png.identifier as CFString, 1, nil) else { throw CocoaError(.fileWriteUnknown) }
        let props: [CFString: Any] = [
            kCGImagePropertyDPIWidth: 144, kCGImagePropertyDPIHeight: 144,
            kCGImagePropertyExifDictionary: [kCGImagePropertyExifUserComment: "Screenshot"],
        ]
        CGImageDestinationAddImage(d, img, props as CFDictionary)
        if !CGImageDestinationFinalize(d) { throw CocoaError(.fileWriteUnknown) }
        let old = try? Data(contentsOf: url)
        if let o = old, o == data as Data { return .same }
        try (data as Data).write(to: url, options: .atomic)
        return old == nil ? .new : .changed
    }
}

// MARK: - Code colouring

struct CodeTheme {
    var bg: NSColor, fg: NSColor, kw: NSColor, str: NSColor, com: NSColor, num: NSColor, type: NSColor, gutter: NSColor
    static let dark = CodeTheme(bg: hex(0x1F2229), fg: hex(0xDCDFE4), kw: hex(0xC792EA), str: hex(0xA5D6A7), com: hex(0x7F8896), num: hex(0xF0A070), type: hex(0x6FB3F2), gutter: hex(0x555B66))
    static let light = CodeTheme(bg: hex(0xFFFFFF), fg: hex(0x24292F), kw: hex(0xA626A4), str: hex(0x2F7D32), com: hex(0x8A9199), num: hex(0xB35900), type: hex(0x1F5FBF), gutter: hex(0xB8BEC6))
    static let solar = CodeTheme(bg: hex(0x0B2A33), fg: hex(0xC5D0D1), kw: hex(0x9FBF3B), str: hex(0x3FB5A8), com: hex(0x6F8A90), num: hex(0xE08055), type: hex(0x4BA3E3), gutter: hex(0x3E5C64))
}

func colour(_ line: String, _ t: CodeTheme, comment: String, keywords: Set<String>) -> [(String, NSColor)] {
    var out: [(String, NSColor)] = []
    var word = ""
    let chars = Array(line)
    func flush() {
        guard !word.isEmpty else { return }
        var c = t.fg
        if keywords.contains(word) { c = t.kw }
        else if word.first!.isNumber { c = t.num }
        else if word.first!.isUppercase, word.count > 1 { c = t.type }
        out.append((word, c)); word = ""
    }
    var i = 0
    while i < chars.count {
        let rest = String(chars[i...])
        if rest.hasPrefix(comment) { flush(); out.append((rest, t.com)); return out }
        let ch = chars[i]
        if ch == "\"" || ch == "'" || ch == "`" {
            flush()
            var j = i + 1
            while j < chars.count, chars[j] != ch { j += 1 }
            let end = min(j, chars.count - 1)
            out.append((String(chars[i...end]), t.str)); i = end + 1; continue
        }
        if ch.isLetter || ch.isNumber || ch == "_" { word.append(ch) } else { flush(); out.append((String(ch), t.fg)) }
        i += 1
    }
    flush()
    return out
}

extension Canvas {
    /// Code with optional line numbers; returns the y below the last line.
    @discardableResult
    func code(_ src: String, _ x: CGFloat, _ y: CGFloat, _ size: CGFloat, _ t: CodeTheme, comment: String = "//", keywords: Set<String>,
              from: Int? = 1, lh: CGFloat = 1.6, f: Face = .menlo, marks: [Int: NSColor] = [:]) -> CGFloat {
        var cy = y
        let step = (size * lh).rounded()
        for (i, l) in src.components(separatedBy: "\n").enumerated() {
            if let m = marks[i] { rect(x - 44, cy, w - x + 44, step, m) }
            if let n = from { text("\(n + i)", x - 14, cy, size - 1, t.gutter, f: f, align: .right, lh: step / (size - 1)) }
            if !l.isEmpty { spans(colour(l, t, comment: comment, keywords: keywords), x, cy, size, f: f, lh: lh) }
            cy += step
        }
        return cy
    }
}
