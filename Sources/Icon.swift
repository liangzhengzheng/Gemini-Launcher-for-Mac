import AppKit
let destination = URL(fileURLWithPath: CommandLine.arguments[1])
for size in [16, 32, 128, 256, 512] {
    for scale in [1, 2] {
        let px = size * scale
        let bitmap = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: px, pixelsHigh: px,
            bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
            colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
        NSGraphicsContext.saveGraphicsState()
        let ctx = NSGraphicsContext(bitmapImageRep: bitmap)!
        NSGraphicsContext.current = ctx
        let factor = CGFloat(px) / 1024
        ctx.cgContext.scaleBy(x: factor, y: factor)
        let tile = NSBezierPath(roundedRect: NSRect(x: 100, y: 100, width: 824, height: 824),
                                xRadius: 191, yRadius: 191)
        // Pink at the upper left, lilac at the lower right.
        let gradient = NSGradient(colors: [
            NSColor(srgbRed: 1.00, green: 0.82, blue: 0.90, alpha: 1),
            NSColor(srgbRed: 0.94, green: 0.68, blue: 0.88, alpha: 1),
            NSColor(srgbRed: 0.76, green: 0.64, blue: 0.95, alpha: 1),
            NSColor(srgbRed: 0.63, green: 0.56, blue: 0.91, alpha: 1)])!
        gradient.draw(in: tile, angle: -52)
        NSGraphicsContext.saveGraphicsState()
        tile.addClip()
        let bloom = NSGradient(starting: NSColor(srgbRed: 1, green: 0.84, blue: 0.93, alpha: 0.55),
                               ending: NSColor(srgbRed: 1, green: 0.84, blue: 0.93, alpha: 0))!
        let center = NSPoint(x: 138, y: 240)
        bloom.draw(fromCenter: center, radius: 0, toCenter: center, radius: 545, options: [])
        NSGraphicsContext.restoreGraphicsState()

        let shadow = NSShadow()
        shadow.shadowColor = NSColor(srgbRed: 0.34, green: 0.14, blue: 0.58, alpha: 0.23)
        shadow.shadowBlurRadius = max(1, factor * 17)
        shadow.shadowOffset = NSSize(width: 0, height: -factor * 7)
        shadow.set()
        NSColor.white.setFill()
        let star = NSBezierPath()
        star.move(to: NSPoint(x: 446, y: 805))
        star.curve(to: NSPoint(x: 716, y: 535), controlPoint1: NSPoint(x: 484, y: 625), controlPoint2: NSPoint(x: 536, y: 573))
        star.curve(to: NSPoint(x: 446, y: 265), controlPoint1: NSPoint(x: 536, y: 497), controlPoint2: NSPoint(x: 484, y: 445))
        star.curve(to: NSPoint(x: 176, y: 535), controlPoint1: NSPoint(x: 408, y: 445), controlPoint2: NSPoint(x: 356, y: 497))
        star.curve(to: NSPoint(x: 446, y: 805), controlPoint1: NSPoint(x: 356, y: 573), controlPoint2: NSPoint(x: 408, y: 625))
        star.fill()
        NSColor.white.setStroke()
        // An original, continuous cat outline. Optical weight increases at Dock sizes.
        let cat = NSBezierPath()
        cat.move(to: NSPoint(x: 694, y: 215))
        cat.curve(to: NSPoint(x: 566, y: 309), controlPoint1: NSPoint(x: 615, y: 215), controlPoint2: NSPoint(x: 566, y: 247))
        cat.curve(to: NSPoint(x: 580, y: 424), controlPoint1: NSPoint(x: 566, y: 350), controlPoint2: NSPoint(x: 571, y: 390))
        cat.curve(to: NSPoint(x: 644, y: 383), controlPoint1: NSPoint(x: 602, y: 419), controlPoint2: NSPoint(x: 625, y: 401))
        cat.curve(to: NSPoint(x: 744, y: 383), controlPoint1: NSPoint(x: 677, y: 392), controlPoint2: NSPoint(x: 711, y: 392))
        cat.curve(to: NSPoint(x: 808, y: 424), controlPoint1: NSPoint(x: 763, y: 401), controlPoint2: NSPoint(x: 786, y: 419))
        cat.curve(to: NSPoint(x: 822, y: 309), controlPoint1: NSPoint(x: 817, y: 390), controlPoint2: NSPoint(x: 822, y: 350))
        cat.curve(to: NSPoint(x: 694, y: 215), controlPoint1: NSPoint(x: 822, y: 247), controlPoint2: NSPoint(x: 773, y: 215))
        cat.close()
        cat.lineWidth = px <= 32 ? 49 : (px <= 64 ? 39 : 32)
        cat.lineJoinStyle = .round
        cat.stroke()
        if px >= 48 {
            let eyes = NSBezierPath()
            eyes.move(to: NSPoint(x: 631, y: 319))
            eyes.line(to: NSPoint(x: 659, y: 306))
            eyes.move(to: NSPoint(x: 757, y: 319))
            eyes.line(to: NSPoint(x: 729, y: 306))
            eyes.lineWidth = px <= 64 ? 29 : 23
            eyes.lineCapStyle = .round
            eyes.stroke()
        }
        NSGraphicsContext.restoreGraphicsState()
        let suffix = scale == 1 ? "" : "@2x"
        let filename = "icon_\(size)x\(size)\(suffix).png"
        try bitmap.representation(using: .png, properties: [:])!.write(to: destination.appendingPathComponent(filename))
    }
}
