import Cocoa

final class CleanLockWindow: NSWindow {
    var blankTouchBar: NSTouchBar?

    override func makeTouchBar() -> NSTouchBar? {
        return blankTouchBar
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    private let autoUnlockSecondsKey = "CleanLockAutoUnlockSeconds"
    private let hideControlStripKey = "CleanLockHideControlStrip"
    private let blackScreenOverlayKey = "CleanLockBlackScreenOverlay"
    private let autoUnlockOptions = [0, 30, 60, 120]

    private let inputBlocker = InputBlocker()
    private let touchBarController = TouchBarController()
    private let screenOverlay = ScreenOverlayController()

    private var window: CleanLockWindow!
    private var lockBadge: LockBadgeView!
    private var statusLabel: NSTextField!
    private var statsLabel: NSTextField!
    private var autoUnlockControl: NSSegmentedControl!
    private var hideControlStripSwitch: NSSwitch!
    private var blackScreenSwitch: NSSwitch!
    private var actionButton: NSButton!
    private var hintLabel: NSTextField!

    private var sessionTimer: Timer?
    private var permissionPollTimer: Timer?
    private var waitingForAccessibilityPermission = false
    private var elapsedSeconds = 0
    private var autoUnlockTargetSeconds = 0
    private var blockedKeyCount = 0

    func applicationDidFinishLaunching(_ notification: Notification) {
        touchBarController.recoverControlStripIfNeeded()
        NSApp.isAutomaticCustomizeTouchBarMenuItemEnabled = false
        setupMainMenu()
        setupInputBlockerCallback()
        setupWindow()
        loadSettings()
        updateUIForUnlockedState()
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    func applicationDidBecomeActive(_ notification: Notification) {
        checkAccessibilityPermissionResolved()
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        stopPollingForAccessibilityPermission()
        unlockInput()
        return true
    }

    func applicationWillTerminate(_ notification: Notification) {
        stopPollingForAccessibilityPermission()
        unlockInput()
    }

    private func setupInputBlockerCallback() {
        inputBlocker.onKeyBlocked = { [weak self] in
            guard let self = self else { return }
            self.blockedKeyCount += 1
            self.updateStatsLabelForLockedState()
            self.lockBadge.pulseBlockedFeedback()
        }
    }

    private func setupMainMenu() {
        let mainMenu = NSMenu()
        let appMenuItem = NSMenuItem()
        mainMenu.addItem(appMenuItem)

        let appMenu = NSMenu(title: "CleanLock")
        let quitItem = NSMenuItem(
            title: "Quit CleanLock",
            action: #selector(NSApplication.terminate(_:)),
            keyEquivalent: "q"
        )
        appMenu.addItem(quitItem)
        appMenuItem.submenu = appMenu

        NSApp.mainMenu = mainMenu
    }

    private func setupWindow() {
        let contentRect = NSRect(x: 0, y: 0, width: 360, height: 310)
        let styleMask: NSWindow.StyleMask = [.titled, .closable, .miniaturizable, .fullSizeContentView]

        window = CleanLockWindow(
            contentRect: contentRect,
            styleMask: styleMask,
            backing: .buffered,
            defer: false
        )
        window.title = "CleanLock"
        window.titleVisibility = .hidden
        window.titlebarAppearsTransparent = true
        window.isMovableByWindowBackground = true
        window.isReleasedWhenClosed = false
        window.center()

        let blankBar = touchBarController.makeBlankTouchBar()
        window.blankTouchBar = blankBar
        window.touchBar = blankBar

        let visualEffect = NSVisualEffectView(frame: contentRect)
        visualEffect.material = .underWindowBackground
        visualEffect.blendingMode = .behindWindow
        visualEffect.state = .active
        window.contentView = visualEffect

        // Header hero
        lockBadge = LockBadgeView(frame: .zero)
        lockBadge.translatesAutoresizingMaskIntoConstraints = false

        statusLabel = NSTextField(labelWithString: "Ready to Clean")
        statusLabel.font = NSFont.systemFont(ofSize: 17, weight: .bold)
        statusLabel.alignment = .center

        statsLabel = NSTextField(labelWithString: "Keyboard, media keys & Touch Bar")
        statsLabel.font = NSFont.monospacedDigitSystemFont(ofSize: 12, weight: .regular)
        statsLabel.textColor = .secondaryLabelColor
        statsLabel.alignment = .center

        let headerStack = NSStackView(views: [lockBadge, statusLabel, statsLabel])
        headerStack.orientation = .vertical
        headerStack.alignment = .centerX
        headerStack.spacing = 4
        headerStack.setCustomSpacing(8, after: lockBadge)

        // Settings card
        let card = NSView()
        card.wantsLayer = true
        card.layer?.cornerRadius = 10
        card.layer?.backgroundColor = NSColor.labelColor.withAlphaComponent(0.05).cgColor
        card.layer?.borderWidth = 1
        card.layer?.borderColor = NSColor.labelColor.withAlphaComponent(0.08).cgColor
        card.translatesAutoresizingMaskIntoConstraints = false

        autoUnlockControl = NSSegmentedControl(
            labels: ["Off", "30s", "1m", "2m"],
            trackingMode: .selectOne,
            target: self,
            action: #selector(autoUnlockChanged)
        )
        autoUnlockControl.controlSize = .small
        autoUnlockControl.segmentStyle = .rounded

        hideControlStripSwitch = NSSwitch()
        hideControlStripSwitch.controlSize = .small
        hideControlStripSwitch.target = self
        hideControlStripSwitch.action = #selector(hideControlStripChanged)

        blackScreenSwitch = NSSwitch()
        blackScreenSwitch.controlSize = .small
        blackScreenSwitch.target = self
        blackScreenSwitch.action = #selector(blackScreenChanged)

        let row1 = makeSettingRow(title: "Auto-Unlock", control: autoUnlockControl)
        let sep1 = makeHairlineSeparator()
        let row2 = makeSettingRow(title: "Hide Touch Bar Strip", control: hideControlStripSwitch)
        let sep2 = makeHairlineSeparator()
        let row3 = makeSettingRow(title: "Black Screen Overlay", control: blackScreenSwitch)

        let cardStack = NSStackView(views: [row1, sep1, row2, sep2, row3])
        cardStack.orientation = .vertical
        cardStack.alignment = .leading
        cardStack.spacing = 8
        cardStack.translatesAutoresizingMaskIntoConstraints = false
        card.addSubview(cardStack)

        NSLayoutConstraint.activate([
            cardStack.topAnchor.constraint(equalTo: card.topAnchor, constant: 10),
            cardStack.bottomAnchor.constraint(equalTo: card.bottomAnchor, constant: -10),
            cardStack.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: 12),
            cardStack.trailingAnchor.constraint(equalTo: card.trailingAnchor, constant: -12),
            row1.widthAnchor.constraint(equalTo: cardStack.widthAnchor),
            sep1.widthAnchor.constraint(equalTo: cardStack.widthAnchor),
            row2.widthAnchor.constraint(equalTo: cardStack.widthAnchor),
            sep2.widthAnchor.constraint(equalTo: cardStack.widthAnchor),
            row3.widthAnchor.constraint(equalTo: cardStack.widthAnchor)
        ])

        // Primary action button
        actionButton = NSButton(
            title: "Lock for Cleaning",
            target: self,
            action: #selector(toggleLock)
        )
        actionButton.bezelStyle = .rounded
        actionButton.controlSize = .large
        actionButton.keyEquivalent = ""
        actionButton.translatesAutoresizingMaskIntoConstraints = false

        // Footer hint
        hintLabel = NSTextField(wrappingLabelWithString: "Use trackpad/mouse to unlock. Drag window to wipe behind it.")
        hintLabel.font = NSFont.systemFont(ofSize: 11)
        hintLabel.textColor = .secondaryLabelColor
        hintLabel.alignment = .center
        hintLabel.maximumNumberOfLines = 2

        let rootStack = NSStackView(views: [headerStack, card, actionButton, hintLabel])
        rootStack.orientation = .vertical
        rootStack.alignment = .centerX
        rootStack.spacing = 14
        rootStack.setCustomSpacing(10, after: actionButton)
        rootStack.translatesAutoresizingMaskIntoConstraints = false

        visualEffect.addSubview(rootStack)

        NSLayoutConstraint.activate([
            lockBadge.widthAnchor.constraint(equalToConstant: 72),
            lockBadge.heightAnchor.constraint(equalToConstant: 72),
            card.widthAnchor.constraint(equalTo: rootStack.widthAnchor),
            actionButton.widthAnchor.constraint(equalTo: rootStack.widthAnchor),
            actionButton.heightAnchor.constraint(equalToConstant: 32),
            rootStack.topAnchor.constraint(equalTo: visualEffect.topAnchor, constant: 26),
            rootStack.leadingAnchor.constraint(equalTo: visualEffect.leadingAnchor, constant: 20),
            rootStack.trailingAnchor.constraint(equalTo: visualEffect.trailingAnchor, constant: -20),
            rootStack.bottomAnchor.constraint(lessThanOrEqualTo: visualEffect.bottomAnchor, constant: -16)
        ])
    }

    private func makeSettingRow(title: String, control: NSView) -> NSStackView {
        let label = NSTextField(labelWithString: title)
        label.font = NSFont.systemFont(ofSize: 12.5, weight: .medium)
        label.textColor = .labelColor

        let spacer = NSView()
        spacer.setContentHuggingPriority(.defaultLow, for: .horizontal)

        let row = NSStackView(views: [label, spacer, control])
        row.orientation = .horizontal
        row.alignment = .centerY
        row.spacing = 8
        return row
    }

    private func makeHairlineSeparator() -> NSView {
        let sep = NSView()
        sep.wantsLayer = true
        sep.layer?.backgroundColor = NSColor.labelColor.withAlphaComponent(0.08).cgColor
        sep.translatesAutoresizingMaskIntoConstraints = false
        sep.heightAnchor.constraint(equalToConstant: 1).isActive = true
        return sep
    }

    private func loadSettings() {
        let defaults = UserDefaults.standard
        let savedSeconds = defaults.integer(forKey: autoUnlockSecondsKey)
        if let index = autoUnlockOptions.firstIndex(of: savedSeconds) {
            autoUnlockControl.selectedSegment = index
        } else {
            autoUnlockControl.selectedSegment = 0
        }

        if defaults.object(forKey: hideControlStripKey) == nil {
            hideControlStripSwitch.state = .on
        } else {
            hideControlStripSwitch.state = defaults.bool(forKey: hideControlStripKey) ? .on : .off
        }

        blackScreenSwitch.state = defaults.bool(forKey: blackScreenOverlayKey) ? .on : .off
    }

    @objc private func autoUnlockChanged() {
        let index = autoUnlockControl.selectedSegment
        let seconds = (index >= 0 && index < autoUnlockOptions.count) ? autoUnlockOptions[index] : 0
        UserDefaults.standard.set(seconds, forKey: autoUnlockSecondsKey)
    }

    @objc private func hideControlStripChanged() {
        UserDefaults.standard.set(hideControlStripSwitch.state == .on, forKey: hideControlStripKey)
    }

    @objc private func blackScreenChanged() {
        let enabled = (blackScreenSwitch.state == .on)
        UserDefaults.standard.set(enabled, forKey: blackScreenOverlayKey)

        if inputBlocker.isLocked {
            if enabled {
                screenOverlay.show()
            } else {
                screenOverlay.hide()
            }
            updateLockedWindowLevel()
        }
    }

    @objc private func toggleLock() {
        if inputBlocker.isLocked {
            unlockInput()
        } else {
            lockInput()
        }
    }

    private func lockInput() {
        guard !inputBlocker.isLocked else { return }

        if let failure = inputBlocker.lock() {
            switch failure {
            case .accessibilityNotGranted:
                statusLabel.stringValue = "Accessibility Required"
                statusLabel.textColor = .systemOrange
                statsLabel.stringValue = "Permission needed to lock keyboard"
                hintLabel.stringValue = "Enable CleanLock in System Settings > Privacy & Security > Accessibility, then retry."
                startPollingForAccessibilityPermission()
            case .tapCreationFailed:
                statusLabel.stringValue = "Failed to Lock Input"
                statusLabel.textColor = .systemRed
                statsLabel.stringValue = "Event tap could not be created"
                hintLabel.stringValue = "Quit and reopen CleanLock after granting Accessibility permission."
            case .runLoopSourceFailed:
                statusLabel.stringValue = "Failed to Lock Input"
                statusLabel.textColor = .systemRed
                statsLabel.stringValue = "Run loop source error"
                hintLabel.stringValue = "Please reopen CleanLock and try again."
            }
            return
        }

        stopPollingForAccessibilityPermission()
        blockedKeyCount = 0
        elapsedSeconds = 0
        let seg = autoUnlockControl.selectedSegment
        autoUnlockTargetSeconds = (seg >= 0 && seg < autoUnlockOptions.count) ? autoUnlockOptions[seg] : 0

        if hideControlStripSwitch.state == .on {
            touchBarController.hideControlStrip()
        }

        if blackScreenSwitch.state == .on {
            screenOverlay.show()
        }

        updateLockedWindowLevel()
        window.standardWindowButton(.miniaturizeButton)?.isEnabled = false
        autoUnlockControl.isEnabled = false
        hideControlStripSwitch.isEnabled = false

        lockBadge.setLocked(true, animated: true)
        statusLabel.stringValue = "Input Locked"
        statusLabel.textColor = .systemRed
        actionButton.title = "Unlock"
        actionButton.bezelColor = .systemRed
        hintLabel.stringValue = "Use trackpad/mouse to unlock. Drag window to wipe behind it."
        updateStatsLabelForLockedState()

        sessionTimer?.invalidate()
        sessionTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            guard let self = self, self.inputBlocker.isLocked else { return }
            self.elapsedSeconds += 1
            if self.autoUnlockTargetSeconds > 0 && self.elapsedSeconds >= self.autoUnlockTargetSeconds {
                self.unlockInput()
                return
            }
            self.updateStatsLabelForLockedState()
        }

        NSApp.activate(ignoringOtherApps: true)
    }

    private func unlockInput() {
        sessionTimer?.invalidate()
        sessionTimer = nil

        inputBlocker.unlock()
        screenOverlay.hide()
        touchBarController.restoreControlStrip()

        if window != nil {
            window.level = .normal
            window.standardWindowButton(.miniaturizeButton)?.isEnabled = true
            autoUnlockControl.isEnabled = true
            hideControlStripSwitch.isEnabled = true
            updateUIForUnlockedState()
        }
    }

    private func startPollingForAccessibilityPermission() {
        waitingForAccessibilityPermission = true
        permissionPollTimer?.invalidate()
        permissionPollTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            self?.checkAccessibilityPermissionResolved()
        }
    }

    private func stopPollingForAccessibilityPermission() {
        permissionPollTimer?.invalidate()
        permissionPollTimer = nil
        waitingForAccessibilityPermission = false
    }

    private func checkAccessibilityPermissionResolved() {
        guard waitingForAccessibilityPermission, !inputBlocker.isLocked else { return }
        guard inputBlocker.isAccessibilityTrusted else { return }
        stopPollingForAccessibilityPermission()
        updateUIForUnlockedState()
    }

    private func updateLockedWindowLevel() {
        if screenOverlay.isVisible {
            window.level = .screenSaver
        } else {
            window.level = .floating
        }
    }

    private func updateUIForUnlockedState() {
        lockBadge.setLocked(false, animated: true)
        statusLabel.stringValue = "Ready to Clean"
        statusLabel.textColor = .labelColor
        statsLabel.stringValue = "Keyboard, media keys & Touch Bar"
        actionButton.title = "Lock for Cleaning"
        actionButton.bezelColor = nil
        hintLabel.stringValue = "Use trackpad/mouse to unlock. Drag window to wipe behind it."
    }

    private func updateStatsLabelForLockedState() {
        let keyWord = blockedKeyCount == 1 ? "key" : "keys"
        if autoUnlockTargetSeconds > 0 {
            let remaining = max(0, autoUnlockTargetSeconds - elapsedSeconds)
            statsLabel.stringValue = "\(blockedKeyCount) \(keyWord) blocked • \(formatTime(remaining)) left"
        } else {
            statsLabel.stringValue = "\(blockedKeyCount) \(keyWord) blocked • \(formatTime(elapsedSeconds))"
        }
    }

    private func formatTime(_ totalSeconds: Int) -> String {
        let minutes = totalSeconds / 60
        let seconds = totalSeconds % 60
        return String(format: "%02d:%02d", minutes, seconds)
    }
}
