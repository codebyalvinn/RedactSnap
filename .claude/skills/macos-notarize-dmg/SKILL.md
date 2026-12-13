---
name: macos-notarize-dmg
description: Prosedur konfigurasi izin privasi Info.plist, code signing Developer ID, Apple notarization, dan pembuatan installer DMG siap jual.
---

# Packaging, Code Signing & Notarization Workflow

## 1. Transparansi Privasi (`Info.plist`)
- Sertakan `NSScreenCaptureUsageDescription` dengan pesan yang jelas dan meyakinkan:
  `"RedactSnap membutuhkan izin Screen Recording untuk menangkap area layar pilihan Anda. Seluruh pemrosesan OCR dan penyensoran berjalan 100% lokal di Mac Anda tanpa koneksi internet atau unggahan server."`
- Jangan menyertakan framework analitik/telemetri pihak ketiga maupun entitlements jaringan keluar (`com.apple.security.network.client`) jika validasi lisensi hanya dipicu secara eksplisit saat user menekan tombol aktivasi.

## 2. Build Release & Code Signing
- Pastikan sertifikat **Developer ID Application** sudah terpasang di Keychain Access.
- Compile versi Release (Universal Binary):
  ```bash
  xcodebuild -scheme RedactSnap -configuration Release -archivePath build/RedactSnap.xcarchive archive