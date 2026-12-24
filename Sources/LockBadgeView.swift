import Cocoa
import QuartzCore

final class LockBadgeView: NSView {
    private let pulseLayer = CAShapeLayer()
    private let circleLayer = CAShapeLayer()
    private let iconView = NSImageView()
    private var lastPulseTime: CFTimeInterval = 0
    private var isLockedState = false

    override var intrinsicContentSize: NSSize {
        return NSSize(width: 72, height: 72)
    }

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        setupLayers()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setupLayers()
    }

    private func setupLayers() {
        wantsLayer = true
        layer?.masksToBounds = false

        pulseLayer.fillColor = NSColor.clear.cgColor
        pulseLayer.strokeColor = NSColor.systemRed.cgColor
        pulseLayer.lineWidth = 2.5
        pulseLayer.opacity = 0
        pulseLayer.anchorPoint = CGPoint(x: 0.5, y: 0.5)
        layer?.addSublayer(pulseLayer)

        circleLayer.anchorPoint = CGPoint(x: 0.5, y: 0.5)
        circleLayer.lineWidth = 1.5
        layer?.addSublayer(circleLayer)

        iconView.imageScaling = .scaleProportionallyUpOrDown
        iconView.translatesAutoresizingMaskIntoConstraints = false
        addSubview(iconView)

        NSLayoutConstraint.activate([
            iconView.centerXAnchor.constraint(equalTo: centerXAnchor),
            iconView.centerYAnchor.constraint(equalTo: centerYAnchor),
            iconView.widthAnchor.constraint(equalToConstant: 30),
            iconView.heightAnchor.constraint(equalToConstant: 30)
        ])

        setLocked(false, animated: false)
    }

    override func layout() {
        super.layout()

        let center = CGPoint(x: bounds.midX, y: bounds.midY)
        let circleSize: CGFloat = 58
        let circleRect = CGRect(x: 0, y: 0, width: circleSize, height: circleSize)

        CATransaction.begin()
        CATransaction.setDisableActions(true)

        pulseLayer.bounds = circleRect
        pulseLayer.position = center
        pulseLayer.path = CGPath(ellipseIn: circleRect, transform: nil)

        circleLayer.bounds = circleRect
        circleLayer.position = center
        circleLayer.path = CGPath(ellipseIn: circleRect, transform: nil)

        CATransaction.commit()
    }

    func setLocked(_ locked: Bool, animated: Bool) {
        isLockedState = locked

        let symbolName = locked ? "lock.fill" : "lock.open.fill"
        let config = NSImage.SymbolConfiguration(pointSize: 26, weight: .semibold)
        let image = NSImage(systemSymbolName: symbolName, accessibilityDescription: locked ? "Locked" : "Unlocked")?
            .withSymbolConfiguration(config)
        iconView.image = image

        let tintColor: NSColor = locked ? .systemRed : .controlAccentColor
        iconView.contentTintColor = tintColor
        circleLayer.fillColor = tintColor.withAlphaComponent(locked ? 0.18 : 0.13).cgColor
        circleLayer.strokeColor = tintColor.withAlphaComponent(locked ? 0.55 : 0.35).cgColor

        if !locked {
            pulseLayer.removeAllAnimations()
            pulseLayer.opacity = 0
        }

        guard animated else { return }

        let spring = CASpringAnimation(keyPath: "transform.scale")
        spring.fromValue = 0.86
        spring.toValue = 1.0
        spring.damping = 12
        spring.stiffness = 220
        spring.duration = spring.settlingDuration
        circleLayer.add(spring, forKey: "stateScale")
    }

    func pulseBlockedFeedback() {
        guard isLockedState else { return }

        let now = CACurrentMediaTime()
        guard now - lastPulseTime >= 0.12 else { return }
        lastPulseTime = now

        let scaleAnim = CABasicAnimation(keyPath: "transform.scale")
        scaleAnim.fromValue = 1.0
        scaleAnim.toValue = 1.65

        let opacityAnim = CABasicAnimation(keyPath: "opacity")
        opacityAnim.fromValue = 0.65
        opacityAnim.toValue = 0.0

        let group = CAAnimationGroup()
        group.animations = [scaleAnim, opacityAnim]
        group.duration = 0.38
        group.timingFunction = CAMediaTimingFunction(name: .easeOut)
        pulseLayer.removeAnimation(forKey: "blockedPulse")
        pulseLayer.add(group, forKey: "blockedPulse")

        let bounce = CAKeyframeAnimation(keyPath: "transform.scale")
        bounce.values = [1.0, 1.09, 1.0]
        bounce.keyTimes = [0.0, 0.38, 1.0]
        bounce.duration = 0.18
        bounce.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
        circleLayer.add(bounce, forKey: "blockedBounce")
    }
}
