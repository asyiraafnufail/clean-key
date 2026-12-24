<p align="center">
  <img src="assets/icon.png" alt="CleanLock Icon" width="112" />
</p>

<h1 align="center">CleanLock</h1>

<p align="center">
  A lightweight, zero-dependency native macOS utility to lock your keyboard, media keys, and Touch Bar while cleaning your Mac.
</p>

<p align="center">
  <a href="https://github.com/asyiraafnufail/clean-key/releases/latest">
    <img src="https://img.shields.io/github/v/release/asyiraafnufail/clean-key?label=release&style=flat-square&color=0ea5e9" alt="Release" />
  </a>
  <img src="https://img.shields.io/badge/macOS-12.0%2B-000000?style=flat-square&logo=apple&logoColor=white" alt="macOS 12.0+" />
  <img src="https://img.shields.io/badge/arch-arm64%20%7C%20x86__64-2563eb?style=flat-square" alt="Universal Binary" />
  <img src="https://img.shields.io/badge/Swift-5%20%E2%80%A2%20AppKit-F05138?style=flat-square&logo=swift&logoColor=white" alt="Swift 5 AppKit" />
  <img src="https://img.shields.io/badge/dependencies-zero-16a34a?style=flat-square" alt="Zero Dependencies" />
  <a href="LICENSE">
    <img src="https://img.shields.io/badge/license-MIT-64748b?style=flat-square" alt="MIT License" />
  </a>
</p>

---

## Preview

<table>
  <tr>
    <th align="center">Ready to Clean</th>
    <th align="center">Input Locked (Live Feedback)</th>
  </tr>
  <tr>
    <td align="center">
      <img src="assets/screenshot-ready.png?v=2" alt="CleanLock Ready to Clean" width="380" />
    </td>
    <td align="center">
      <img src="assets/screenshot-locked.png?v=2" alt="CleanLock Input Locked" width="380" />
    </td>
  </tr>
</table>

---

## Features

- **Global Input Lock:** Intercepts `keyDown`, `keyUp`, modifier keys (`Shift`, `Cmd`, `Opt`, `Ctrl`), and system/media keys (`Volume`, `Brightness`) via `CGEventTap` with automatic re-enable on timeout.
- **Animated Lock Badge & Pulse Feedback:** SF Symbol padlock transitions smoothly between unlocked and locked states and emits a crimson pulse ring whenever a key press is blocked while wiping.
- **Live Telemetry:** Real-time blocked-key counter and cleaning stopwatch (or countdown when Auto-Unlock is active).
- **Auto-Unlock Timer:** Configurable `Off`, `30s`, `1m`, or `2m` automatic unlock timer persisted in `UserDefaults`.
- **Touch Bar Suppression:** Blanks the Touch Bar (including virtual `esc`) and optionally hides the **Control Strip** while locked, automatically restoring your previous setting on unlock, quit, or next launch after a force-quit.
- **Black Screen Overlay:** Multi-display pure-black overlay to clearly spot dust and smudges; toggleable before locking or live while locked.
- **Native Compact UI:** `360×310` pt window with macOS vibrancy (`NSVisualEffectView`), adaptive Light/Dark Mode, and background drag support.
- **Fail-Safe Unlock:** Closing the window (`×`) or quitting (`⌘Q`) always tears down the event tap, dismisses the black overlay, and restores the Touch Bar Control Strip.

---

## Requirements

- **macOS 12.0 (Monterey)** or later
- **Universal Binary:** Native on both **Apple Silicon (`arm64`)** and **Intel (`x86_64`)** Macs

---

## Installation

1. Download **`CleanLock-universal.dmg`** (or `.zip`) from [GitHub Releases](https://github.com/asyiraafnufail/clean-key/releases/latest).
2. Drag **`CleanLock.app`** into your **Applications** folder.
3. **Gatekeeper Note (Ad-hoc Signed Build):** Because this open-source build is not notarized with a paid Apple Developer ID, macOS Gatekeeper may block the first launch. Run this once in Terminal to remove the quarantine attribute:
   ```bash
   xattr -cr /Applications/CleanLock.app
   ```
4. Launch **CleanLock** and click **Lock for Cleaning** to trigger the Accessibility permission prompt:
   - Open **System Settings → Privacy & Security → Accessibility**
   - Enable **CleanLock**
   - CleanLock automatically detects the permission and returns to **Ready to Clean**.

---

## Build from Source

Requires only macOS Command Line Tools (`swiftc`, `lipo`, `codesign`, `hdiutil`) — **no Xcode project required**.

```bash
git clone https://github.com/asyiraafnufail/clean-key.git
cd clean-key

# Build Universal Binary (arm64 + x86_64), generate AppIcon.icns, sign & verify
bash scripts/build.sh

# Build + package dist/CleanLock-universal.{dmg,zip} and SHA256SUMS.txt
bash scripts/package_release.sh
```

---

## Project Structure

```text
clean-key/
├── Sources/
│   ├── main.swift                    # AppKit bootstrap (regular Dock app)
│   ├── AppDelegate.swift             # Window, compact UI, timer & settings
│   ├── LockBadgeView.swift           # Animated SF Symbol badge & pulse ring
│   ├── InputBlocker.swift            # CGEventTap interception & AX trust check
│   ├── TouchBarController.swift      # Blank Touch Bar & Control Strip recovery
│   └── ScreenOverlayController.swift # Multi-display black screen overlay
├── scripts/
│   ├── build.sh                      # Universal Binary build & codesign
│   ├── package_release.sh            # DMG, ZIP & SHA-256 release packager
│   ├── generate_icon.swift           # Headless AppIcon.icns generator
│   └── generate_screenshots.swift    # README preview screenshot renderer
├── assets/
│   ├── icon.png
│   ├── screenshot-ready.png
│   └── screenshot-locked.png
├── LICENSE
└── README.md
```

---

## Privacy, Safety & Hardware Notes

- **100% Offline:** Zero network access, zero analytics, zero telemetry, zero third-party packages.
- **Power / Touch ID Button:** Directly wired to hardware and cannot be intercepted by software. Avoid pressing it while wiping.
- **Emergency Control Strip Restore:** If CleanLock is ever force-quit while locked, reopening CleanLock automatically restores your Control Strip. You can also restore it manually via Terminal:
  ```bash
  defaults write com.apple.touchbar.agent PresentationModeGlobal appWithControlStrip && pkill -x ControlStrip
  ```

---

## License

Released under the [MIT License](LICENSE).
