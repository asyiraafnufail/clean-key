# CleanLock v2 (macOS Utility)

A lightweight, zero-dependency native macOS utility (`AppKit` + `QuartzCore` + `CoreGraphics`) to lock keyboard, modifier keys, media keys, and Touch Bar while cleaning your Mac.

## Requirements

- **macOS 12.0 (Monterey)** or later
- **Universal Binary:** Native support for both **Apple Silicon (`arm64`)** and **Intel (`x86_64`)** Macs

## Features (v2)

- **Compact Modern UI (`360×310` pt, English):** Native vibrancy background (`NSVisualEffectView`), draggable window background, and adaptive Light/Dark Mode.
- **Animated Lock Badge & Live Pulse Feedback:** SF Symbol lock icon animates smoothly on lock/unlock and emits a crimson pulse ring whenever a key or media press is blocked.
- **Live Telemetry:** Real-time blocked-key counter and cleaning stopwatch (`0 keys blocked • 00:12`) or countdown when Auto-Unlock is active.
- **Auto-Unlock Timer:** `Off` | `30s` | `1m` | `2m` (persisted in `UserDefaults`).
- **Hide Touch Bar Strip Toggle:** Automatically blanks the Touch Bar (including virtual `esc`) and hides Control Strip while locked, then restores your previous setting on unlock/quit (with Force-Quit recovery on next launch).
- **Black Screen Overlay Toggle:** Fullscreen pure-black overlay across all displays to spot dust while cleaning; can be toggled before locking or live while locked.
- **Custom App Icon:** Programmatically generated `AppIcon.icns` for crisp display in Dock & Spotlight.

## Installation (Public Release)

1. Download `CleanLock-2.0-universal.dmg` (or `.zip`) from Releases and drag `CleanLock.app` to **Applications**.
2. **Gatekeeper Note (Ad-hoc Signed Build):** Because this build is not notarized with a paid Apple Developer ID, macOS Gatekeeper may block the first launch. Run this once in Terminal to remove the quarantine flag:
   ```bash
   xattr -cr /Applications/CleanLock.app
   ```
3. Launch `CleanLock.app` and grant Accessibility permission when prompted:
   - **System Settings > Privacy & Security > Accessibility** → enable **CleanLock**.
   - If rebuilding with ad-hoc signing, toggle CleanLock off and back on once if macOS asks again.
4. Click **Lock for Cleaning** and wipe safely. Use trackpad/mouse to click **Unlock**, or close the window (`×`) as a fail-safe.

## Hardware Limitation & Emergency Restore

- **Power / Touch ID button:** Hardware-wired and cannot be blocked by software. Avoid pressing it while wiping.
- **Emergency Control Strip restore (if ever force-quit while locked):** Reopening CleanLock automatically restores Control Strip. You can also run:
  ```bash
  defaults write com.apple.touchbar.agent PresentationModeGlobal appWithControlStrip && pkill -x ControlStrip
  ```

## Project Structure & Build

- `Sources/main.swift` — AppKit bootstrap
- `Sources/AppDelegate.swift` — Window, compact UI, timer & settings
- `Sources/LockBadgeView.swift` — Animated SF Symbol badge & pulse ring
- `Sources/InputBlocker.swift` — `CGEventTap` interception & live counter callback
- `Sources/TouchBarController.swift` — Blank Touch Bar & Control Strip hide/restore/recovery
- `Sources/ScreenOverlayController.swift` — Multi-display black screen overlay
- `scripts/generate_icon.swift` — Generates `AppIcon.icns`
- `scripts/build.sh` — Universal Binary build (`x86_64` + `arm64`), ad-hoc sign, and verify
- `scripts/package_release.sh` — Builds `.zip`, `.dmg`, and `SHA256SUMS.txt` into `dist/`

Build Universal Binary only:
```bash
bash scripts/build.sh
```

Package public release artifacts (`dist/`):
```bash
bash scripts/package_release.sh
```
