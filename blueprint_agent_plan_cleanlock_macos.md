# Blueprint & Agent Plan: CleanLock (macOS Utility)

Dokumen ini berisi spesifikasi teknis dan langkah eksekusi terstruktur untuk agen di **Antigravity** guna membangun, mengompilasi, dan memverifikasi **CleanLock**—aplikasi utilitas macOS native super ringan untuk mengunci keyboard dan Touch Bar saat membersihkan perangkat (*cleaning*).

---

## 1. Blueprint Aplikasi

### 1.1 Visi & Prinsip Desain
* **Minimalis & Klasik:** Aplikasi desktop biasa (*regular Dock app*), **bukan** menu bar app. Antarmuka hanya terdiri dari satu jendela kecil (`320x180` pt) dengan 1 label status dan 1 tombol utama.
* **Zero Dependency & Zero Bloat:** Hanya menggunakan `Cocoa` / `AppKit` dan `CoreGraphics` bawaan macOS. Tidak memerlukan proyek Xcode (`.xcodeproj`) atau package pihak ketiga.
* **Bebas Iklan & Offline:** Tidak memiliki koneksi jaringan, telemetri, atau mekanisme *update* otomatis.

### 1.2 Arsitektur Sistem
* **Input Interception (Keyboard & Media Keys):**
  * Menggunakan `CGEvent.tapCreate` pada level `.cgSessionEventTap` dengan penempatan `.headInsertEventTap`.
  * *Event mask* yang diblokir: `keyDown`, `keyUp`, `flagsChanged` (modifier Shift/Cmd/Opt/Ctrl), serta *event* sistem/media (`1 << 14` / `NX_SYSDEFINED`).
  * Memiliki mekanisme *auto-reenable* jika macOS menonaktifkan *tap* akibat `tapDisabledByTimeout` atau `tapDisabledByUserInput`.
* **Touch Bar Suppression:**
  * Mengimplementasikan `NSTouchBarDelegate` dengan `defaultItemIdentifiers = []` sehingga area Touch Bar aplikasi tampil hitam polos saat jendela aktif/terkunci.
  * *(Opsional)* Menyediakan opsi eksekusi terminal ringan (`pkill "Control Strip"`) jika pengguna ingin mematikan tombol *Control Strip* di sisi kanan selama sesi *cleaning* (akan dipulihkan otomatis oleh macOS *launchd*).
* **Window Management:**
  * `window.level = .floating` saat terkunci agar tombol **Buka Kunci** selalu dapat diklik menggunakan trackpad/mouse tanpa tertutupi jendela lain.
  * `app.setActivationPolicy(.regular)` untuk memastikan aplikasi muncul sebagai jendela standar di Dock.
* **Packaging (`.app` Bundle):**
  * Dikompilasi langsung menggunakan `swiftc` ke dalam struktur standar:
    ```text
    CleanLock.app/
    └── Contents/
        ├── Info.plist
        └── MacOS/
            └── CleanLock
    ```

### 1.3 Keamanan & Keterbatasan macOS
* **Accessibility Permission:** Wajib memeriksa `AXIsProcessTrustedWithOptions` sebelum mengaktifkan `CGEventTap`. Jika belum diizinkan, tampilkan pesan status yang jelas di UI tanpa *crash*.
* **Tombol Fisik Power / Touch ID:** Terhubung langsung ke *hardware* dan tidak dapat dicegat oleh perangkat lunak. Cantumkan catatan ini pada README/panduan pengguna.
* **Fail-Safe:** `unlockInput()` wajib dipanggil pada `applicationShouldTerminateAfterLastWindowClosed` dan `applicationWillTerminate` agar keyboard tidak pernah terjebak dalam kondisi terkunci setelah aplikasi ditutup.

---

## 2. Agent Execution Plan (Antigravity)

Agen harus mengeksekusi fase-fase berikut secara berurutan dan memverifikasi setiap *gate* sebelum melanjutkan.

### Phase 1: Inisialisasi Struktur Proyek
* **Tugas:**
  1. Buat direktori kerja `cleanlock-mac/`.
  2. Buat struktur bundle `CleanLock.app/Contents/MacOS/`.
* **Verifikasi:**
  * Pastikan direktori `cleanlock-mac/CleanLock.app/Contents/MacOS/` tersedia.

### Phase 2: Pembuatan `Info.plist`
* **Tugas:**
  1. Buat file `CleanLock.app/Contents/Info.plist` dengan properti minimum:
     * `CFBundleExecutable`: `CleanLock`
     * `CFBundleIdentifier`: `com.local.cleanlock`
     * `CFBundleName`: `CleanLock`
     * `CFBundlePackageType`: `APPL`
     * `CFBundleShortVersionString`: `1.0`
     * `LSMinimumSystemVersion`: `12.0`
     * `NSHighResolutionCapable`: `true`
* **Verifikasi:**
  * Jalankan `plutil -lint CleanLock.app/Contents/Info.plist` dan pastikan hasilnya `OK`.

### Phase 3: Implementasi Source Code (`CleanLock.swift`)
* **Tugas:**
  1. Tulis `CleanLock.swift` menggunakan AppKit (`NSApplicationDelegate`, `NSTouchBarDelegate`).
  2. Implementasikan UI jendela `320x180`:
     * `statusLabel`: menampilkan `"Status: Terbuka"` atau `"Status: TERKUNCI"` (warna merah saat terkunci).
     * `actionButton`: tombol *toggle* `"Kunci untuk Cleaning"` / `"Buka Kunci"`.
     * `hintLabel`: instruksi singkat menggunakan trackpad untuk membuka kunci.
  3. Implementasikan `lockInput()` dengan validasi `AXIsProcessTrustedWithOptions` dan `CGEvent.tapCreate`.
  4. Implementasikan `unlockInput()` untuk menonaktifkan *event tap* dan menghapus `CFRunLoopSource`.
  5. Pastikan `makeBlankTouchBar()` terpasang pada `window.touchBar`.
* **Verifikasi:**
  * Pastikan tidak ada *syntax error*, *memory leak* pada `Unmanaged` pointer, dan `unlockInput()` dipanggil saat aplikasi keluar.

### Phase 4: Kompilasi & Packaging
* **Tugas:**
  1. Jalankan perintah kompilasi:
     ```bash
     swiftc CleanLock.swift -o CleanLock.app/Contents/MacOS/CleanLock -framework Cocoa -O
     ```
  2. Pastikan binary memiliki izin eksekusi (`chmod +x CleanLock.app/Contents/MacOS/CleanLock`).
  3. *(Opsional)* Lakukan *ad-hoc code signing* agar izin Accessibility lebih stabil antar *build*:
     ```bash
     codesign --force --deep --sign - CleanLock.app
     ```
* **Verifikasi:**
  * Pastikan file `CleanLock.app/Contents/MacOS/CleanLock` terbentuk dan lolos `file` check sebagai *Mach-O executable*.

### Phase 5: Dokumentasi Singkat (`README.md`)
* **Tugas:**
  1. Buat `README.md` berisi cara menjalankan `CleanLock.app`, cara mengaktifkan izin **System Settings > Privacy & Security > Accessibility**, dan peringatan mengenai tombol fisik Power/Touch ID.
* **Verifikasi:**
  * Pastikan seluruh artefak bersih dan siap digunakan oleh pengguna.

---

## 3. Definition of Done (Checklist Akhir)
- [x] `CleanLock.app` berhasil dikompilasi tanpa *error* atau *warning* kritis.
- [x] Aplikasi berjalan sebagai jendela desktop biasa (bukan *menu bar item*).
- [x] `Info.plist` valid (`plutil -lint` = `OK`).
- [x] Izin Accessibility ditangani dengan anggun tanpa *crash*.
- [x] `unlockInput()` selalu membersihkan *event tap* saat jendela ditutup.

---

## 4. Status Pencapaian & Evolusi Implementasi (`v1.0.0`)

Seluruh target MVP blueprint telah **100% tercapai** dan diperluas ke rilis publik **CleanLock v1.0.0**:

- **Arsitektur Modular (`Sources/`):** Dipecah dari file tunggal menjadi `main.swift`, `AppDelegate.swift`, `LockBadgeView.swift`, `InputBlocker.swift`, `TouchBarController.swift`, dan `ScreenOverlayController.swift` (tetap *zero-dependency* tanpa `.xcodeproj`).
- **UI Modern Compact (`360×310` pt, English):** Latar vibrancy `NSVisualEffectView`, adaptif Light/Dark Mode, `titlebarAppearsTransparent`, dan `isMovableByWindowBackground`.
- **Animasi & Feedback Langsung:** `LockBadgeView` menampilkan SF Symbol gembok dengan animasi *spring scale* dan **pulse ring merah** saat tombol diblokir, ditambah **live blocked-key counter** & stopwatch/countdown.
- **Fitur Tambahan:**
  - **Auto-Unlock Timer:** `Off` | `30s` | `1m` | `2m` (persisted di `UserDefaults`).
  - **Hide Touch Bar Strip:** Blank Touch Bar + virtual `esc`, auto-hide/restore Control Strip (`PresentationModeGlobal`), lengkap dengan pemulihan otomatis pasca Force Quit.
  - **Black Screen Overlay:** Overlay layar hitam polos multi-display (`NSScreen.screens`, *live-toggleable*).
  - **Accessibility Auto-Detection:** Otomatis beralih ke `"Ready to Clean"` saat izin diaktifkan di System Settings.
- **Packaging & Rilis Publik:**
  - **Custom App Icon:** `AppIcon.icns` (`1024×1024`) dibuat secara programatik lewat `scripts/generate_icon.swift`.
  - **Universal Binary:** Native **`x86_64` + `arm64`** (`macOS 12.0 Monterey+`) melalui `scripts/build.sh` (termasuk auto-refresh metadata `touch` + `lsregister`).
  - **Distribusi:** `scripts/package_release.sh` menghasilkan `dist/CleanLock-universal.dmg`, `dist/CleanLock-universal.zip`, dan `dist/SHA256SUMS.txt`, dengan catatan rilis siap pakai di `release/v1.0.0.md`.
  - **Dokumentasi & Lisensi:** `README.md` profesional (ikon, preview screenshot `assets/ss.jpg`, badges, panduan Gatekeeper `xattr -cr`) dan `LICENSE` (MIT).