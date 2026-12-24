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
    let h: CGFloat = 30
    let pill = NSBezierPath(roundedRect: NSRect(x: x, y: y, width: w, height: h), xRadius: h / 2, yRadius: h / 2)
    let alpha: CGFloat = enabled ? 1.0 : 0.45

    if on {
        accent.withAlphaComponent(alpha).setFill()
    } else {
        NSColor.white.withAlphaComponent(0.18 * alpha).setFill()
    }
    pill.fill()

    let knobSize: CGFloat = 24
    let knobX = on ? (x + w - knobSize - 3) : (x + 3)
    let knobRect = NSRect(x: knobX, y: y + 3, width: knobSize, height: knobSize)
    let knob = NSBezierPath(ovalIn: knobRect)
    NSColor.white.withAlphaComponent(enabled ? 1.0 : 0.72).setFill()
    knob.fill()
}

func renderScreenshot(locked: Bool, outputPath: String) throws {
    let width = 840
    let height = 750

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
        fromCenter: NSPoint(x: 420, y: 410),
        radius: 0,
        toCenter: NSPoint(x: 420, y: 410),
        radius: 380,
        options: []
    )

    // CleanLock window (720×650 centered at winY = 50)
    let winW: CGFloat = 720
    let winH: CGFloat = 650
    let winX: CGFloat = (CGFloat(width) - winW) / 2
    let winY: CGFloat = 50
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
    let dotY = winY + winH - 38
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

    // Lock hero badge (center at winY + 534, radius 52, outer pulse 74)
    let badgeCenter = NSPoint(x: winX + winW / 2, y: winY + 534)

    if locked {
        // Active concentric pulse ring
        let outerRing = NSBezierPath(ovalIn: NSRect(
            x: badgeCenter.x - 74,
            y: badgeCenter.y - 74,
            width: 148,
            height: 148
        ))
        redAccent.withAlphaComponent(0.28).setStroke()
        outerRing.lineWidth = 3.5
        outerRing.stroke()

        let midRing = NSBezierPath(ovalIn: NSRect(
            x: badgeCenter.x - 64,
            y: badgeCenter.y - 64,
            width: 128,
            height: 128
        ))
        redAccent.withAlphaComponent(0.42).setStroke()
        midRing.lineWidth = 3
        midRing.stroke()
    }

    let badgeRect = NSRect(x: badgeCenter.x - 52, y: badgeCenter.y - 52, width: 104, height: 104)
    let badgePath = NSBezierPath(ovalIn: badgeRect)
    activeColor.withAlphaComponent(locked ? 0.20 : 0.15).setFill()
    badgePath.fill()
    activeColor.withAlphaComponent(locked ? 0.62 : 0.40).setStroke()
    badgePath.lineWidth = 3
    badgePath.stroke()

    drawPadlock(center: badgeCenter, scale: 1.50, locked: locked, color: activeColor)

    // Status & telemetry labels (generous gap above settings card)
    drawText(
        locked ? "Input Locked" : "Ready to Clean",
        in: NSRect(x: winX + 40, y: winY + 406, width: winW - 80, height: 42),
        font: NSFont.systemFont(ofSize: 34, weight: .bold),
        color: locked ? redAccent : NSColor.white
    )

    drawText(
        locked ? "24 keys blocked  •  00:42 left" : "Keyboard, media keys & Touch Bar",
        in: NSRect(x: winX + 40, y: winY + 372, width: winW - 80, height: 30),
        font: NSFont.monospacedDigitSystemFont(ofSize: 22, weight: .regular),
        color: NSColor.white.withAlphaComponent(0.64)
    )

    // Settings card (winY + 144 .. winY + 348, 3 rows × 68 px)
    let cardRect = NSRect(x: winX + 40, y: winY + 144, width: winW - 80, height: 204)
    let cardPath = NSBezierPath(roundedRect: cardRect, xRadius: 20, yRadius: 20)
    NSColor.white.withAlphaComponent(0.06).setFill()
    cardPath.fill()
    NSColor.white.withAlphaComponent(0.10).setStroke()
    cardPath.lineWidth = 1.5
    cardPath.stroke()

    // Card row separators
    let sep1Y = cardRect.minY + 136
    let sep2Y = cardRect.minY + 68
    NSColor.white.withAlphaComponent(0.09).setFill()
    NSRect(x: cardRect.minX + 24, y: sep1Y, width: cardRect.width - 48, height: 1.5).fill()
    NSRect(x: cardRect.minX + 24, y: sep2Y, width: cardRect.width - 48, height: 1.5).fill()

    let labelFont = NSFont.systemFont(ofSize: 23, weight: .medium)
    let labelColor = NSColor.white.withAlphaComponent(0.92)
    let dimmedLabelColor = NSColor.white.withAlphaComponent(locked ? 0.50 : 0.92)

    // Row 1: Auto-Unlock segmented control
    drawText(
        "Auto-Unlock",
        in: NSRect(x: cardRect.minX + 24, y: sep1Y + 18, width: 220, height: 32),
        font: labelFont,
        color: dimmedLabelColor,
        alignment: .left
    )

    let segW: CGFloat = 280
    let segH: CGFloat = 38
    let segX = cardRect.maxX - 24 - segW
    let segY = sep1Y + 15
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
            in: NSRect(x: segX + CGFloat(idx) * itemW, y: segY + 6, width: itemW, height: 26),
            font: NSFont.systemFont(ofSize: 19, weight: idx == selectedIdx ? .semibold : .regular),
            color: lblColor
        )
    }

    // Row 2: Hide Touch Bar Strip
    drawText(
        "Hide Touch Bar Strip",
        in: NSRect(x: cardRect.minX + 24, y: sep2Y + 18, width: 320, height: 32),
        font: labelFont,
        color: dimmedLabelColor,
        alignment: .left
    )
    drawToggle(x: cardRect.maxX - 24 - 60, y: sep2Y + 19, on: true, enabled: !locked, accent: blueAccent)

    // Row 3: Black Screen Overlay
    drawText(
        "Black Screen Overlay",
        in: NSRect(x: cardRect.minX + 24, y: cardRect.minY + 18, width: 320, height: 32),
        font: labelFont,
        color: labelColor,
        alignment: .left
    )
    drawToggle(x: cardRect.maxX - 24 - 60, y: cardRect.minY + 19, on: locked, enabled: true, accent: blueAccent)

    // Primary action button
    let btnRect = NSRect(x: winX + 40, y: winY + 64, width: winW - 80, height: 58)
    let btnPath = NSBezierPath(roundedRect: btnRect, xRadius: 14, yRadius: 14)
    activeColor.setFill()
    btnPath.fill()

    drawText(
        locked ? "Unlock" : "Lock for Cleaning",
        in: NSRect(x: btnRect.minX, y: btnRect.minY + 12, width: btnRect.width, height: 34),
        font: NSFont.systemFont(ofSize: 24, weight: .semibold),
        color: .white
    )

    // Footer hint
    drawText(
        "Use trackpad/mouse to unlock. Drag window to wipe behind it.",
        in: NSRect(x: winX + 40, y: winY + 22, width: winW - 80, height: 26),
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
