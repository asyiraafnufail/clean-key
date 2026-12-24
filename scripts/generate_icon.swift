import Cocoa

let fm = FileManager.default
let outputURL = URL(fileURLWithPath: "CleanLock.app/Contents/Resources/AppIcon.icns")
try fm.createDirectory(at: outputURL.deletingLastPathComponent(), withIntermediateDirectories: true)

func renderIconPNG(pixelSize: Int) throws -> Data {
    guard let rep = NSBitmapImageRep(
        bitmapDataPlanes: nil,
        pixelsWide: pixelSize,
        pixelsHigh: pixelSize,
        bitsPerSample: 8,
        samplesPerPixel: 4,
        hasAlpha: true,
        isPlanar: false,
        colorSpaceName: .deviceRGB,
        bytesPerRow: 0,
        bitsPerPixel: 0
    ), let context = NSGraphicsContext(bitmapImageRep: rep) else {
        throw NSError(domain: "IconGen", code: 1)
    }

    let size = CGFloat(pixelSize)
    rep.size = NSSize(width: size, height: size)

    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = context

    NSColor.clear.setFill()
    NSRect(x: 0, y: 0, width: size, height: size).fill()

    let inset = size * 0.08
    let squircleRect = NSRect(x: inset, y: inset, width: size - inset * 2, height: size - inset * 2)
    let cornerRadius = squircleRect.width * 0.225
    let squirclePath = NSBezierPath(roundedRect: squircleRect, xRadius: cornerRadius, yRadius: cornerRadius)

    // Background gradient
    NSGraphicsContext.saveGraphicsState()
    squirclePath.addClip()
    if let bgGradient = NSGradient(colors: [
        NSColor(calibratedRed: 0.141, green: 0.200, blue: 0.310, alpha: 1.0), // #24334F
        NSColor(calibratedRed: 0.071, green: 0.102, blue: 0.161, alpha: 1.0)  // #121A29
    ]) {
        bgGradient.draw(in: squircleRect, angle: -90)
    }

    // Subtle radial cyan glow
    let glowCenter = NSPoint(x: size * 0.5, y: size * 0.52)
    if let glowGradient = NSGradient(colors: [
        NSColor(calibratedRed: 0.22, green: 0.74, blue: 0.97, alpha: 0.34),
        NSColor(calibratedRed: 0.22, green: 0.74, blue: 0.97, alpha: 0.0)
    ]) {
        glowGradient.draw(fromCenter: glowCenter, radius: 0, toCenter: glowCenter, radius: size * 0.38, options: [])
    }
    NSGraphicsContext.restoreGraphicsState()

    // Crisp translucent inner rim
    squirclePath.lineWidth = max(1.0, size * 0.014)
    NSColor.white.withAlphaComponent(0.18).setStroke()
    squirclePath.stroke()

    // Vector shield
    let cx = size * 0.5
    let shieldTop = size * 0.74
    let shieldBottom = size * 0.24
    let shieldHalfW = size * 0.225
    let shieldShoulderY = size * 0.66
    let shieldMidY = size * 0.44

    let shield = NSBezierPath()
    shield.move(to: NSPoint(x: cx, y: shieldTop))
    shield.curve(
        to: NSPoint(x: cx + shieldHalfW, y: shieldShoulderY),
        controlPoint1: NSPoint(x: cx + shieldHalfW * 0.45, y: shieldTop - size * 0.01),
        controlPoint2: NSPoint(x: cx + shieldHalfW * 0.85, y: shieldShoulderY + size * 0.025)
    )
    shield.line(to: NSPoint(x: cx + shieldHalfW, y: shieldMidY))
    shield.curve(
        to: NSPoint(x: cx, y: shieldBottom),
        controlPoint1: NSPoint(x: cx + shieldHalfW, y: size * 0.32),
        controlPoint2: NSPoint(x: cx + size * 0.08, y: shieldBottom + size * 0.02)
    )
    shield.curve(
        to: NSPoint(x: cx - shieldHalfW, y: shieldMidY),
        controlPoint1: NSPoint(x: cx - size * 0.08, y: shieldBottom + size * 0.02),
        controlPoint2: NSPoint(x: cx - shieldHalfW, y: size * 0.32)
    )
    shield.line(to: NSPoint(x: cx - shieldHalfW, y: shieldShoulderY))
    shield.curve(
        to: NSPoint(x: cx, y: shieldTop),
        controlPoint1: NSPoint(x: cx - shieldHalfW * 0.85, y: shieldShoulderY + size * 0.025),
        controlPoint2: NSPoint(x: cx - shieldHalfW * 0.45, y: shieldTop - size * 0.01)
    )
    shield.close()

    if let shieldGradient = NSGradient(colors: [
        NSColor(calibratedRed: 0.40, green: 0.86, blue: 1.00, alpha: 0.95),
        NSColor(calibratedRed: 0.14, green: 0.56, blue: 0.88, alpha: 0.95)
    ]) {
        shieldGradient.draw(in: shield, angle: -90)
    }
    shield.lineWidth = max(1.0, size * 0.015)
    NSColor.white.withAlphaComponent(0.75).setStroke()
    shield.stroke()

    // Padlock shackle inside shield
    let shackleW = size * 0.115
    let shackleH = size * 0.105
    let bodyW = size * 0.175
    let bodyH = size * 0.135
    let bodyY = size * 0.395
    let bodyRect = NSRect(x: cx - bodyW / 2, y: bodyY, width: bodyW, height: bodyH)

    let shackle = NSBezierPath()
    let shackleBottomY = bodyY + bodyH - size * 0.01
    let shackleRadius = shackleW / 2
    let shackleArchCenterY = shackleBottomY + shackleH - shackleRadius
    shackle.move(to: NSPoint(x: cx - shackleRadius, y: shackleBottomY))
    shackle.line(to: NSPoint(x: cx - shackleRadius, y: shackleArchCenterY))
    shackle.appendArc(
        withCenter: NSPoint(x: cx, y: shackleArchCenterY),
        radius: shackleRadius,
        startAngle: 180,
        endAngle: 0,
        clockwise: true
    )
    shackle.line(to: NSPoint(x: cx + shackleRadius, y: shackleBottomY))
    shackle.lineWidth = max(1.5, size * 0.030)
    shackle.lineCapStyle = .round
    NSColor.white.setStroke()
    shackle.stroke()

    // Padlock body
    let bodyPath = NSBezierPath(roundedRect: bodyRect, xRadius: size * 0.028, yRadius: size * 0.028)
    NSColor.white.setFill()
    bodyPath.fill()

    // Keyhole cutout dot
    let dotSize = size * 0.034
    let dotRect = NSRect(x: cx - dotSize / 2, y: bodyY + bodyH * 0.44, width: dotSize, height: dotSize)
    let dotPath = NSBezierPath(ovalIn: dotRect)
    NSColor(calibratedRed: 0.10, green: 0.18, blue: 0.30, alpha: 1.0).setFill()
    dotPath.fill()

    let stemW = size * 0.018
    let stemH = size * 0.040
    let stemRect = NSRect(x: cx - stemW / 2, y: bodyY + bodyH * 0.20, width: stemW, height: stemH)
    let stemPath = NSBezierPath(roundedRect: stemRect, xRadius: stemW / 2, yRadius: stemW / 2)
    stemPath.fill()

    context.flushGraphics()
    NSGraphicsContext.restoreGraphicsState()

    guard let pngData = rep.representation(using: .png, properties: [:]) else {
        throw NSError(domain: "IconGen", code: 2)
    }
    return pngData
}

func appendBigEndianUInt32(_ value: UInt32, to data: inout Data) {
    var be = value.bigEndian
    withUnsafeBytes(of: &be) { data.append(contentsOf: $0) }
}

let chunks: [(String, Int)] = [
    ("icp4", 16),
    ("icp5", 32),
    ("icp6", 64),
    ("ic07", 128),
    ("ic08", 256),
    ("ic09", 512),
    ("ic10", 1024),
    ("ic11", 32),
    ("ic12", 64),
    ("ic13", 256),
    ("ic14", 512)
]

var pngCache: [Int: Data] = [:]
var body = Data()

for (tag, size) in chunks {
    let png: Data
    if let cached = pngCache[size] {
        png = cached
    } else {
        png = try renderIconPNG(pixelSize: size)
        pngCache[size] = png
    }

    body.append(contentsOf: tag.utf8)
    appendBigEndianUInt32(UInt32(8 + png.count), to: &body)
    body.append(png)
}

var icns = Data()
icns.append(contentsOf: "icns".utf8)
appendBigEndianUInt32(UInt32(8 + body.count), to: &icns)
icns.append(body)

try icns.write(to: outputURL)
print("Generated \(outputURL.path) (\(icns.count) bytes)")
