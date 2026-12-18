import AppKit
// アプリのアイコン（黒地に青いストップウォッチ）を描いて iconset に書き出す
let out = CommandLine.arguments[1]
try? FileManager.default.createDirectory(atPath: out, withIntermediateDirectories: true)
func draw(_ px: Int) -> Data {
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: px, pixelsHigh: px, bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    let s = CGFloat(px), u = s / 1024
    let inset = 100 * u
    let r = NSRect(x: inset, y: inset, width: s - 2 * inset, height: s - 2 * inset)
    NSColor(red: 0.03, green: 0.035, blue: 0.05, alpha: 1).setFill()
    NSBezierPath(roundedRect: r, xRadius: 185 * u, yRadius: 185 * u).fill()
    let blue = NSColor(red: 0.24, green: 0.48, blue: 1.0, alpha: 1)
    let c = NSPoint(x: s / 2, y: s / 2 - 30 * u), rad = 250 * u
    let ring = NSBezierPath(); ring.appendArc(withCenter: c, radius: rad, startAngle: 0, endAngle: 360)
    ring.lineWidth = 56 * u; blue.setStroke(); ring.stroke()
    blue.setFill()
    NSBezierPath(roundedRect: NSRect(x: s / 2 - 60 * u, y: c.y + rad + 40 * u, width: 120 * u, height: 70 * u), xRadius: 18 * u, yRadius: 18 * u).fill()
    let hand = NSBezierPath(); hand.move(to: c); hand.line(to: NSPoint(x: c.x, y: c.y + rad * 0.62))
    hand.move(to: c); hand.line(to: NSPoint(x: c.x + rad * 0.45, y: c.y - rad * 0.12))
    hand.lineWidth = 44 * u; hand.lineCapStyle = .round; NSColor.white.setStroke(); hand.stroke()
    NSGraphicsContext.restoreGraphicsState()
    return rep.representation(using: .png, properties: [:])!
}
for (name, px) in [("16x16", 16), ("16x16@2x", 32), ("32x32", 32), ("32x32@2x", 64), ("128x128", 128), ("128x128@2x", 256), ("256x256", 256), ("256x256@2x", 512), ("512x512", 512), ("512x512@2x", 1024)] {
    try! draw(px).write(to: URL(fileURLWithPath: "\(out)/icon_\(name).png"))
}
