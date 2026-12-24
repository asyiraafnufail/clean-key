import Cocoa

let fm = FileManager.default
let assetsURL = URL(fileURLWithPath: "assets")
try fm.createDirectory(at: assetsURL, withIntermediateDirectories: true)

func drawText(
    _ text: String,
    in rect: NSRect,
    font: NSFont,
    color: NSColor,
    alignment: NSTextAlignment = .center
) {
    let style = NSMutableParagraphStyle()
    style.alignment = alignment
    style.lineBreakMode = .byWordWrapping
    let attrs: [NSAttributedString.Key: Any] = [
        .font: font,
        .foregroundColor: color,
        .paragraphStyle: style
    ]
    NSAttributedString(string: text, attributes: attrs).draw(in: rect)
}

func drawPadlock(center: NSPoint, scale: CGFloat, locked: Bool, color: NSColor) {
    let bodyW = 24 * scale
    let bodyH = 18 * scale
    let bodyY = center.y - bodyH * 0.62
    let bodyRect = NSRect(x: center.x - bodyW / 2, y: bodyY, width: bodyW, height: bodyH)

    // Shackle
    let shackleRadius = 6.8 * scale
    let shackleBottomY = bodyY + bodyH - 1.5 * scale
    let shackleTopY = shackleBottomY + 10.5 * scale
    let shackle = NSBezierPath()
    shackle.lineWidth = 3.2 * scale
    shackle.lineCapStyle = .round

    if locked {
        shackle.move(to: NSPoint(x: center.x - shackleRadius, y: shackleBottomY))
        shackle.line(to: NSPoint(x: center.x - shackleRadius, y: shackleTopY - shackleRadius))
        shackle.appendArc(
            withCenter: NSPoint(x: center.x, y: shackleTopY - shackleRadius),
            radius: shackleRadius,
            startAngle: 180,
            endAngle: 0,
            clockwise: true
        )
        shackle.line(to: NSPoint(x: center.x + shackleRadius, y: shackleBottomY))
    } else {
        shackle.move(to: NSPoint(x: center.x - shackleRadius, y: shackleBottomY))
        shackle.line(to: NSPoint(x: center.x - shackleRadius, y: shackleTopY - shackleRadius + 2 * scale))
        shackle.appendArc(
            withCenter: NSPoint(x: center.x, y: shackleTopY - shackleRadius + 2 * scale),
            radius: shackleRadius,
            startAngle: 180,
            endAngle: 0,
            clockwise: true
        )
        shackle.line(to: NSPoint(x: center.x + shackleRadius, y: shackleTopY - 4 * scale))
    }
    color.setStroke()
    shackle.stroke()

    // Body
    let bodyPath = NSBezierPath(roundedRect: bodyRect, xRadius: 4.5 * scale, yRadius: 4.5 * scale)
    color.setFill()
    bodyPath.fill()
}

func drawToggle(x: CGFloat, y: CGFloat, on: Bool, enabled: Bool, accent: NSColor) {
    let w: CGFloat = 60
    let h: CGFloat = 32
    let pill = NSBezierPath(roundedRect: NSRect(x: x, y: y, width: w, height: h), xRadius: h / 2, yRadius: h / 2)
    let alpha: CGFloat = enabled ? 1.0 : 0.45

    if on {
        accent.withAlphaComponent(alpha).setFill()
    } else {
        NSColor.white.withAlphaComponent(0.18 * alpha).setFill()
    }
    pill.fill()

    let knobSize: CGFloat = 26
    let knobX = on ? (x + w - knobSize - 3) : (x + 3)
    let knobRect = NSRect(x: knobX, y: y + 3, width: knobSize, height: knobSize)
    let knob = NSBezierPath(ovalIn: knobRect)
    NSColor.white.withAlphaComponent(enabled ? 1.0 : 0.72).setFill()
    knob.fill()
}

func renderScreenshot(locked: Bool, outputPath: String) throws {
    let width = 840
    let height = 720

    guard let rep = NSBitmapImageRep(
        bitmapDataPlanes: nil,
        pixelsWide: width,
        pixelsHigh: height,
        bitsPerSample: 8,
        samplesPerPixel: 4,
        hasAlpha: true,
        isPlanar: false,
        colorSpaceName: .deviceRGB,
        bytesPerRow: 0,
        bitsPerPixel: 0
    ), let context = NSGraphicsContext(bitmapImageRep: rep) else {
        throw NSError(domain: "ScreenshotGen", code: 1)
    }

    let canvas = NSRect(x: 0, y: 0, width: width, height: height)
    rep.size = canvas.size

    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = context

    // Subtle dark studio backdrop
    let bg = NSGradient(colors: [
        NSColor(calibratedRed: 0.11, green: 0.14, blue: 0.21, alpha: 1.0),
        NSColor(calibratedRed: 0.06, green: 0.07, blue: 0.11, alpha: 1.0)
    ])!
    bg.draw(in: canvas, angle: -135)

    // Soft ambient accent glow behind window
    let ambientColor = locked
        ? NSColor(calibratedRed: 0.95, green: 0.26, blue: 0.29, alpha: 0.16)
        : NSColor(calibratedRed: 0.20, green: 0.62, blue: 0.98, alpha: 0.16)
    let ambient = NSGradient(colors: [ambientColor, ambientColor.withAlphaComponent(0.0)])!
    ambient.draw(
        fromCenter: NSPoint(x: 420, y: 390),
        radius: 0,
        toCenter: NSPoint(x: 420, y: 390),
        radius: 360,
        options: []
    )

    // CleanLock window (360×310 scaled 2× = 720×620)
    let winW: CGFloat = 720
    let winH: CGFloat = 620
    let winX: CGFloat = (CGFloat(width) - winW) / 2
    let winY: CGFloat = (CGFloat(height) - winH) / 2
    let winRect = NSRect(x: winX, y: winY, width: winW, height: winH)
    let winPath = NSBezierPath(roundedRect: winRect, xRadius: 24, yRadius: 24)

    // Window drop shadow
    let shadow = NSShadow()
    shadow.shadowColor = NSColor.black.withAlphaComponent(0.55)
    shadow.shadowOffset = NSSize(width: 0, height: -22)
    shadow.shadowBlurRadius = 48
    NSGraphicsContext.saveGraphicsState()
    shadow.set()
    NSColor(calibratedRed: 0.14, green: 0.15, blue: 0.17, alpha: 0.94).setFill()
    winPath.fill()
    NSGraphicsContext.restoreGraphicsState()

    // Window surface fill & subtle vibrancy tint
    NSGraphicsContext.saveGraphicsState()
    winPath.addClip()
    let winGrad = NSGradient(colors: [
        NSColor(calibratedRed: 0.18, green: 0.19, blue: 0.22, alpha: 0.95),
        NSColor(calibratedRed: 0.13, green: 0.14, blue: 0.16, alpha: 0.96)
    ])!
    winGrad.draw(in: winRect, angle: -90)
    NSGraphicsContext.restoreGraphicsState()

    // Window crisp hairline border
    winPath.lineWidth = 1.5
    NSColor.white.withAlphaComponent(0.14).setStroke()
    winPath.stroke()

    // macOS traffic lights
    let dotY = winY + winH - 36
    let redDot = NSColor(calibratedRed: 1.00, green: 0.37, blue: 0.34, alpha: 1.0)
    let yellowDot = NSColor(calibratedRed: 1.00, green: 0.74, blue: 0.18, alpha: 1.0)
    let disabledDot = NSColor.white.withAlphaComponent(0.18)

    let dots: [(CGFloat, NSColor)] = [
        (winX + 28, redDot),
        (winX + 68, locked ? disabledDot : yellowDot),
        (winX + 108, disabledDot)
    ]
    for (dx, color) in dots {
        let dot = NSBezierPath(ovalIn: NSRect(x: dx, y: dotY, width: 22, height: 22))
        color.setFill()
        dot.fill()
    }

    // Accent colors
    let blueAccent = NSColor(calibratedRed: 0.22, green: 0.60, blue: 1.00, alpha: 1.0)
    let redAccent = NSColor(calibratedRed: 1.00, green: 0.27, blue: 0.27, alpha: 1.0)
    let activeColor = locked ? redAccent : blueAccent

    // Lock hero badge
    let badgeCenter = NSPoint(x: winX + winW / 2, y: winY + winH - 122)

    if locked {
        // Active concentric pulse ring
        let outerRing = NSBezierPath(ovalIn: NSRect(
            x: badgeCenter.x - 86,
            y: badgeCenter.y - 86,
            width: 172,
            height: 172
        ))
        redAccent.withAlphaComponent(0.28).setStroke()
        outerRing.lineWidth = 4
        outerRing.stroke()

        let midRing = NSBezierPath(ovalIn: NSRect(
            x: badgeCenter.x - 71,
            y: badgeCenter.y - 71,
            width: 142,
            height: 142
        ))
        redAccent.withAlphaComponent(0.42).setStroke()
        midRing.lineWidth = 3.5
        midRing.stroke()
    }

    let badgeRect = NSRect(x: badgeCenter.x - 58, y: badgeCenter.y - 58, width: 116, height: 116)
    let badgePath = NSBezierPath(ovalIn: badgeRect)
    activeColor.withAlphaComponent(locked ? 0.20 : 0.15).setFill()
    badgePath.fill()
    activeColor.withAlphaComponent(locked ? 0.62 : 0.40).setStroke()
    badgePath.lineWidth = 3
    badgePath.stroke()

    drawPadlock(center: badgeCenter, scale: 1.65, locked: locked, color: activeColor)

    // Status & telemetry labels
    drawText(
        locked ? "Input Locked" : "Ready to Clean",
        in: NSRect(x: winX + 40, y: winY + winH - 252, width: winW - 80, height: 48),
        font: NSFont.systemFont(ofSize: 34, weight: .bold),
        color: locked ? redAccent : NSColor.white
    )

    drawText(
        locked ? "24 keys blocked  •  00:42 left" : "Keyboard, media keys & Touch Bar",
        in: NSRect(x: winX + 40, y: winY + winH - 292, width: winW - 80, height: 34),
        font: NSFont.monospacedDigitSystemFont(ofSize: 23, weight: .regular),
        color: NSColor.white.withAlphaComponent(0.62)
    )

    // Settings card
    let cardRect = NSRect(x: winX + 40, y: winY + 150, width: winW - 80, height: 222)
    let cardPath = NSBezierPath(roundedRect: cardRect, xRadius: 20, yRadius: 20)
    NSColor.white.withAlphaComponent(0.06).setFill()
    cardPath.fill()
    NSColor.white.withAlphaComponent(0.10).setStroke()
    cardPath.lineWidth = 1.5
    cardPath.stroke()

    // Card row separators
    let sep1Y = cardRect.minY + 148
    let sep2Y = cardRect.minY + 74
    NSColor.white.withAlphaComponent(0.09).setFill()
    NSRect(x: cardRect.minX + 24, y: sep1Y, width: cardRect.width - 48, height: 1.5).fill()
    NSRect(x: cardRect.minX + 24, y: sep2Y, width: cardRect.width - 48, height: 1.5).fill()

    let labelFont = NSFont.systemFont(ofSize: 24, weight: .medium)
    let labelColor = NSColor.white.withAlphaComponent(0.92)
    let dimmedLabelColor = NSColor.white.withAlphaComponent(locked ? 0.50 : 0.92)

    // Row 1: Auto-Unlock segmented control
    drawText(
        "Auto-Unlock",
        in: NSRect(x: cardRect.minX + 24, y: sep1Y + 21, width: 220, height: 34),
        font: labelFont,
        color: dimmedLabelColor,
        alignment: .left
    )

    let segW: CGFloat = 280
    let segH: CGFloat = 42
    let segX = cardRect.maxX - 24 - segW
    let segY = sep1Y + 16
    let segRect = NSRect(x: segX, y: segY, width: segW, height: segH)
    let segBg = NSBezierPath(roundedRect: segRect, xRadius: 10, yRadius: 10)
    NSColor.white.withAlphaComponent(locked ? 0.06 : 0.12).setFill()
    segBg.fill()

    let selectedIdx = locked ? 2 : 0
    let itemW = segW / 4
    let selRect = NSRect(x: segX + CGFloat(selectedIdx) * itemW + 3, y: segY + 3, width: itemW - 6, height: segH - 6)
    let selPath = NSBezierPath(roundedRect: selRect, xRadius: 7, yRadius: 7)
    NSColor.white.withAlphaComponent(locked ? 0.14 : 0.28).setFill()
    selPath.fill()

    let segLabels = ["Off", "30s", "1m", "2m"]
    for (idx, lbl) in segLabels.enumerated() {
        let lblColor = locked
            ? NSColor.white.withAlphaComponent(idx == selectedIdx ? 0.65 : 0.40)
            : NSColor.white.withAlphaComponent(idx == selectedIdx ? 1.0 : 0.72)
        drawText(
            lbl,
            in: NSRect(x: segX + CGFloat(idx) * itemW, y: segY + 7, width: itemW, height: 28),
            font: NSFont.systemFont(ofSize: 20, weight: idx == selectedIdx ? .semibold : .regular),
            color: lblColor
        )
    }

    // Row 2: Hide Touch Bar Strip
    drawText(
        "Hide Touch Bar Strip",
        in: NSRect(x: cardRect.minX + 24, y: sep2Y + 21, width: 320, height: 34),
        font: labelFont,
        color: dimmedLabelColor,
        alignment: .left
    )
    drawToggle(x: cardRect.maxX - 24 - 60, y: sep2Y + 21, on: true, enabled: !locked, accent: blueAccent)

    // Row 3: Black Screen Overlay
    drawText(
        "Black Screen Overlay",
        in: NSRect(x: cardRect.minX + 24, y: cardRect.minY + 21, width: 320, height: 34),
        font: labelFont,
        color: labelColor,
        alignment: .left
    )
    drawToggle(x: cardRect.maxX - 24 - 60, y: cardRect.minY + 21, on: locked, enabled: true, accent: blueAccent)

    // Primary action button
    let btnRect = NSRect(x: winX + 40, y: winY + 70, width: winW - 80, height: 60)
    let btnPath = NSBezierPath(roundedRect: btnRect, xRadius: 14, yRadius: 14)
    activeColor.setFill()
    btnPath.fill()

    drawText(
        locked ? "Unlock" : "Lock for Cleaning",
        in: NSRect(x: btnRect.minX, y: btnRect.minY + 13, width: btnRect.width, height: 34),
        font: NSFont.systemFont(ofSize: 25, weight: .semibold),
        color: .white
    )

    // Footer hint
    drawText(
        "Use trackpad/mouse to unlock. Drag window to wipe behind it.",
        in: NSRect(x: winX + 40, y: winY + 24, width: winW - 80, height: 28),
        font: NSFont.systemFont(ofSize: 19, weight: .regular),
        color: NSColor.white.withAlphaComponent(0.52)
    )

    context.flushGraphics()
    NSGraphicsContext.restoreGraphicsState()

    guard let pngData = rep.representation(using: .png, properties: [:]) else {
        throw NSError(domain: "ScreenshotGen", code: 2)
    }
    try pngData.write(to: URL(fileURLWithPath: outputPath))
    print("Generated \(outputPath) (\(pngData.count) bytes)")
}

try renderScreenshot(locked: false, outputPath: "assets/screenshot-ready.png")
try renderScreenshot(locked: true, outputPath: "assets/screenshot-locked.png")
