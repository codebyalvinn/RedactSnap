---
name: xcodegen-build-loop
description: Aturan struktur proyek XcodeGen, kompilasi terminal bersih via xcbeautify, dan manajemen konfigurasi build macOS non-sandboxed.
---

# XcodeGen & Clean Build Workflow

## 1. Aturan Utama Manajemen Proyek
- **Dilarang mengedit `.xcodeproj` secara langsung.** Seluruh penambahan/penghapusan file Swift, aset, atau perubahan build settings wajib dilakukan di `project.yml`, lalu jalankan `xcodegen generate`.
- Pertahankan arsitektur folder modular berikut:
  - `App/` (Entry point, `AppDelegate`, global state)
  - `Core/Capture/` (`ScreenCaptureKit` & seleksi area layar)
  - `Core/Redaction/` (`Vision` OCR, Regex engine, `CoreImage` blur)
  - `UI/MenuBar/` (`NSStatusItem` & popover menu)
  - `UI/HUD/` (Floating Quick-HUD & drag-out view)
  - `Licensing/` (Trial counter & validasi Lemon Squeezy)

## 2. Konfigurasi Target (`project.yml`)
- **Platform:** macOS `13.0`+ (Universal Binary: `arm64` & `x86_64`).
- **Distribusi:** Direct DMG (Non-App Store).
- **Capabilities & Entitlements:**
  - `ENABLE_HARDENED_RUNTIME: YES` (wajib untuk Apple Notarization).
  - App Sandbox **NONAKTIF** (hindari `com.apple.security.app-sandbox` agar penulisan file sementara dan clipboard berjalan tanpa hambatan izin).
  - `LSUIElement: true` di `Info.plist` agar aplikasi berjalan khusus di Menu Bar tanpa ikon Dock.

## 3. Siklus Build & Debugging Hemat Token
- Jalankan kompilasi dari terminal menggunakan perintah:
  ```bash
  xcodegen generate && xcodebuild -scheme RedactSnap -configuration Debug build | xcbeautify