---
name: appkit-hud-bridge
description: Panduan integrasi AppKit dan SwiftUI untuk NSStatusItem Menu Bar, non-activating floating Quick-HUD NSPanel, dan fitur drag-out gambar ke aplikasi eksternal.
---

# AppKit Menu Bar, Floating HUD & Drag-Out Bridge

## 1. Menu Bar Controller (`NSStatusItem`)
- Gunakan `NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)` dengan ikon SF Symbols (`eye.slash.fill` atau `viewfinder`).
- Daftarkan global shortcut (`⌘⇧X`) menggunakan Carbon `RegisterEventHotKey` atau package ringan `KeyboardShortcuts` agar pemicu screenshot bekerja dari aplikasi mana pun tanpa membutuhkan izin *Accessibility*.

## 2. Floating Quick-HUD (`NSPanel` Non-Activating)
- Buat subclass `NSPanel` khusus untuk jendela pratinjau hasil tangkapan di pojok kanan bawah layar:
  - `styleMask: [.nonactivatingPanel, .borderless, .fullSizeContentView]`
  - `level = .floating`
  - `collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]`
  - `backgroundColor = .clear` dan `hasShadow = true`
- **Interaksi Koreksi 1-Klik:**
  - Di dalam tampilan HUD, gambar hasil ditampilkan sebagai lapisan dasar, sementara setiap bounding box hasil OCR dirender sebagai overlay interaktif transparan.
  - User dapat **mengklik kotak mana pun** untuk melakukan *toggle* status sensor (Aktif/Nonaktif). Setiap kali status berubah, `CoreImage` merender ulang gambar dan otomatis memperbarui isi `NSPasteboard.general` secara instan.

## 3. Direct Drag-Out (`NSDraggingSource`)
- Bungkus kartu gambar pratinjau di HUD menggunakan `NSViewRepresentable` yang mengimplementasikan `NSDraggingSource`:
  - `draggingSession(_:sourceOperationMaskFor:)` mengembalikan `.copy`.
  - Saat user mulai menarik gambar keluar dari HUD, tulis file PNG sementara ke `FileManager.default.temporaryDirectory` dan masukkan **baik data PNG maupun `NSURL` file sementara** ke `NSPasteboardItem` agar diterima mulus oleh Slack, Chrome, Discord, WhatsApp, maupun Finder.
- **Kunci Auto-Dismiss:** Nonaktifkan timer auto-hide HUD selama kursor berada di atas HUD (`NSTrackingArea`) atau selama sesi *drag-out* sedang berlangsung.