import AppKit

// Finder positions are specified in points from the upper left of the content area.
let canvas = NSSize(width: 660, height: 460)
let bitmap = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: 1320, pixelsHigh: 920,
                              bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true,
                              isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
bitmap.size = canvas
let context = NSGraphicsContext(bitmapImageRep: bitmap)!
NSGraphicsContext.saveGraphicsState()
NSGraphicsContext.current = context
let bounds = NSRect(origin: .zero, size: canvas)
let ink = NSColor(srgbRed: 0.09, green: 0.14, blue: 0.27, alpha: 1)
let blue = NSColor(srgbRed: 0.42, green: 0.24, blue: 0.70, alpha: 1)
NSColor(srgbRed: 0.965, green: 0.975, blue: 1, alpha: 1).setFill()
bounds.fill()
func glow(_ color: NSColor, _ point: NSPoint, _ radius: CGFloat) {
    NSGradient(starting: color.withAlphaComponent(0.23), ending: color.withAlphaComponent(0))?
        .draw(fromCenter: point, radius: 0, toCenter: point, radius: radius, options: [])
}
glow(.systemPink, NSPoint(x: 56, y: 492), 338)
glow(.systemIndigo, NSPoint(x: 630, y: 478), 344)
glow(.systemPurple, NSPoint(x: 316, y: -115), 296)
func centered(_ string: String, y: CGFloat, font: NSFont, color: NSColor) {
    let text = NSAttributedString(string: string, attributes: [.font: font, .foregroundColor: color])
    text.draw(at: NSPoint(x: (canvas.width - text.size().width) / 2,
                          y: canvas.height - y - text.size().height / 2))
}
centered("Gemini Launcher", y: 48, font: .systemFont(ofSize: 29, weight: .bold), color: ink)
centered("v1.0 Beta   ·   Apple Silicon   ·   macOS 15+", y: 81,
         font: .systemFont(ofSize: 14, weight: .medium), color: blue)
let arrow = NSBezierPath()
arrow.move(to: NSPoint(x: 294, y: 277))
arrow.line(to: NSPoint(x: 366, y: 277))
arrow.move(to: NSPoint(x: 349, y: 294))
arrow.line(to: NSPoint(x: 366, y: 277))
arrow.line(to: NSPoint(x: 349, y: 260))
blue.setStroke()
arrow.lineCapStyle = .round
arrow.lineJoinStyle = .round
arrow.lineWidth = 5
arrow.stroke()
centered("将启动器拖入「应用程序」，安装后请推出磁盘映像", y: 290,
         font: .systemFont(ofSize: 15, weight: .medium), color: ink)
NSGraphicsContext.restoreGraphicsState()
try bitmap.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: CommandLine.arguments[1]))
