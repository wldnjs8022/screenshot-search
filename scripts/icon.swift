// 디자인 도구 없이 앱 아이콘을 그린다: swift scripts/icon.swift <만들 .iconset 폴더>
import AppKit

let folder = URL(filePath: CommandLine.arguments[1], directoryHint: .isDirectory)
try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)

func draw(_ pixels: Int) -> Data {
    let picture = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: pixels, pixelsHigh: pixels, bitsPerSample: 8, samplesPerPixel: 4,
                                   hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState()
    defer { NSGraphicsContext.restoreGraphicsState() }
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: picture)
    let unit = CGFloat(pixels) / 1024
    func box(_ x: CGFloat, _ y: CGFloat, _ width: CGFloat, _ height: CGFloat, _ radius: CGFloat) -> NSBezierPath {
        NSBezierPath(roundedRect: NSRect(x: x * unit, y: y * unit, width: width * unit, height: height * unit), xRadius: radius * unit, yRadius: radius * unit)
    }
    NSGradient(starting: NSColor(red: 0.29, green: 0.47, blue: 0.98, alpha: 1), ending: NSColor(red: 0.16, green: 0.26, blue: 0.72, alpha: 1))!
        .draw(in: box(100, 100, 824, 824, 186), angle: -90)
    NSColor.white.setFill()
    box(232, 330, 560, 420, 44).fill()
    NSColor(white: 0.8, alpha: 1).setFill()
    box(288, 640, 380, 42, 21).fill()
    box(288, 420, 250, 42, 21).fill()
    NSColor(red: 1, green: 0.79, blue: 0.2, alpha: 1).setFill()
    box(272, 510, 330, 82, 22).fill()
    NSColor(white: 0.25, alpha: 1).setFill()
    box(296, 530, 282, 42, 21).fill()
    // 돋보기
    let glass = NSBezierPath(ovalIn: NSRect(x: 560 * unit, y: 300 * unit, width: 230 * unit, height: 230 * unit))
    NSColor(white: 1, alpha: 0.75).setFill()
    glass.fill()
    glass.lineWidth = 44 * unit
    NSColor(red: 0.1, green: 0.16, blue: 0.45, alpha: 1).setStroke()
    glass.stroke()
    let handle = NSBezierPath()
    handle.move(to: NSPoint(x: 762 * unit, y: 328 * unit))
    handle.line(to: NSPoint(x: 846 * unit, y: 244 * unit))
    handle.lineWidth = 60 * unit
    handle.lineCapStyle = .round
    handle.stroke()
    return picture.representation(using: .png, properties: [:])!
}

for points in [16, 32, 128, 256, 512] {
    try draw(points).write(to: folder.appending(path: "icon_\(points)x\(points).png"))
    try draw(points * 2).write(to: folder.appending(path: "icon_\(points)x\(points)@2x.png"))
}
