// Vẽ icon của Kkey: chữ K có dấu sắc trên nền đỏ. Chạy: swift scripts/make-icon.swift <thư-mục.iconset>
import AppKit

let out = URL(fileURLWithPath: CommandLine.arguments[1])
try FileManager.default.createDirectory(at: out, withIntermediateDirectories: true)

func draw(_ pixels: Int) -> Data {
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: pixels, pixelsHigh: pixels,
                               bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                               colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    let scale = CGFloat(pixels) / 1024
    NSGraphicsContext.current!.cgContext.scaleBy(x: scale, y: scale)

    let tile = NSBezierPath(roundedRect: NSRect(x: 100, y: 100, width: 824, height: 824),
                            xRadius: 186, yRadius: 186)
    NSGradient(starting: NSColor(red: 0.93, green: 0.26, blue: 0.22, alpha: 1),
               ending: NSColor(red: 0.68, green: 0.08, blue: 0.14, alpha: 1))!.draw(in: tile, angle: -90)

    let font = NSFont.systemFont(ofSize: 540, weight: .bold)
    let text = NSAttributedString(string: "K", attributes: [.font: font, .foregroundColor: NSColor.white])
    let width = text.size().width
    text.draw(at: NSPoint(x: 512 - width / 2, y: 230 + font.descender))

    let accent = NSBezierPath()
    accent.move(to: NSPoint(x: 500, y: 690))
    accent.line(to: NSPoint(x: 610, y: 815))
    accent.lineWidth = 76
    accent.lineCapStyle = .round
    NSColor(red: 1, green: 0.82, blue: 0.25, alpha: 1).setStroke()
    accent.stroke()

    NSGraphicsContext.restoreGraphicsState()
    return rep.representation(using: .png, properties: [:])!
}

for size in [16, 32, 128, 256, 512] {
    try draw(size).write(to: out.appendingPathComponent("icon_\(size)x\(size).png"))
    try draw(size * 2).write(to: out.appendingPathComponent("icon_\(size)x\(size)@2x.png"))
}
