import Cocoa

final class TouchBarController: NSObject, NSTouchBarDelegate {
    private let touchBarAgentDomain = "com.apple.touchbar.agent" as CFString
    private let presentationModeKey = "PresentationModeGlobal" as CFString
    private let pendingRestoreDefaultsKey = "CleanLockPendingControlStripRestore"
    private let blankEscIdentifier = NSTouchBarItem.Identifier("com.local.cleanlock.blankEsc")

    private var didHideControlStrip = false
    private var previousPresentationMode: String?

    func makeBlankTouchBar() -> NSTouchBar {
        let touchBar = NSTouchBar()
        touchBar.delegate = self
        touchBar.defaultItemIdentifiers = []
        touchBar.escapeKeyReplacementItemIdentifier = blankEscIdentifier
        return touchBar
    }

    func touchBar(
        _ touchBar: NSTouchBar,
        makeItemForIdentifier identifier: NSTouchBarItem.Identifier
    ) -> NSTouchBarItem? {
        if identifier == blankEscIdentifier {
            let item = NSCustomTouchBarItem(identifier: identifier)
            item.view = NSView(frame: .zero)
            return item
        }
        return nil
    }

    func recoverControlStripIfNeeded() {
        guard let savedMode = UserDefaults.standard.string(forKey: pendingRestoreDefaultsKey) else {
            return
        }
        CFPreferencesSetAppValue(presentationModeKey, savedMode as CFString, touchBarAgentDomain)
        CFPreferencesAppSynchronize(touchBarAgentDomain)
        UserDefaults.standard.removeObject(forKey: pendingRestoreDefaultsKey)
        restartControlStrip()
    }

    func hideControlStrip() {
        guard !didHideControlStrip else { return }

        let existing = CFPreferencesCopyAppValue(presentationModeKey, touchBarAgentDomain) as? String
        if existing == "app" {
            return
        }

        let modeToRestore = existing ?? "appWithControlStrip"
        previousPresentationMode = modeToRestore
        UserDefaults.standard.set(modeToRestore, forKey: pendingRestoreDefaultsKey)

        CFPreferencesSetAppValue(presentationModeKey, "app" as CFString, touchBarAgentDomain)
        CFPreferencesAppSynchronize(touchBarAgentDomain)
        didHideControlStrip = true
        restartControlStrip()
    }

    func restoreControlStrip() {
        guard didHideControlStrip else { return }
        didHideControlStrip = false

        let restoreValue = previousPresentationMode ?? "appWithControlStrip"
        CFPreferencesSetAppValue(presentationModeKey, restoreValue as CFString, touchBarAgentDomain)
        CFPreferencesAppSynchronize(touchBarAgentDomain)
        UserDefaults.standard.removeObject(forKey: pendingRestoreDefaultsKey)
        restartControlStrip()
    }

    private func restartControlStrip() {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/pkill")
        process.arguments = ["-x", "ControlStrip"]
        process.standardOutput = FileHandle.nullDevice
        process.standardError = FileHandle.nullDevice
        do {
            try process.run()
            process.waitUntilExit()
        } catch {
            // Ignore if ControlStrip is not running on this Mac.
        }
    }
}
