---
name: macos-vision-pipeline
description: Spesifikasi teknis capture layar via ScreenCaptureKit, OCR lokal menggunakan Apple Vision, deteksi pola sensitif via Regex, dan rendering sensor CoreImage pada layar Retina.
---

# Native Capture, OCR & Redaction Pipeline

## 1. Tangkap Layar (`ScreenCaptureKit`)
- Gunakan `SCShareableContent` dan `SCScreenshotManager` (atau `SCStream` single-frame capture) untuk mengambil gambar area pilihan user dalam resolusi penuh layar Retina (`backingScaleFactor`).
- Sebelum memanggil API capture, cek status izin lewat `CGPreflightScreenCaptureAccess()`. Jika `false`, tampilkan modal penjelasan privasi lokal yang jujur sebelum memicu `CGRequestScreenCaptureAccess()`.

## 2. Pengenalan Teks (`Vision` Framework)
- Gunakan `VNRecognizeTextRequest` dengan konfigurasi wajib:
  - `recognitionLevel = .accurate`
  - `usesLanguageCorrection = false` (**Wajib `false`** agar API key, token acak, kode rahasia, dan alamat email tidak diubah otomatis oleh kamus bahasa).
  - `recognitionLanguages = ["en-US"]`
- Ekstrak bounding box hingga ke level kata/token menggunakan `observation.topCandidates(1).first?.boundingBox(for: range)` agar sensor hanya menutupi teks sensitif, bukan seluruh baris kalimat.

## 3. Deteksi Pola Sensitif (100% Lokal via Regex)
Jalankan pencocokan pola pada setiap token/baris hasil OCR untuk kategori berikut:
- **Email:** `[A-Z0-9a-z._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,64}`
- **API Keys & Tokens:** Prefix umum (`sk-`, `ghp_`, `glpat-`, `AKIA`, `xoxb-`, `Bearer `) serta string alfanumerik berentropi tinggi minimal 24 karakter tanpa spasi.
- **Nomor Telepon:** Format internasional & lokal (`+62`, `08xx`, `+1`, tanda kurung/strip dengan 9–15 digit).
- **Kartu Kredit / Debit:** 13–19 digit (dengan atau tanpa spasi/strip) yang lolos validasi algoritma Luhn.
- **IPv4 Address:** `\b(?:\d{1,3}\.){3}\d{1,3}\b`

## 4. Kalibrasi Koordinat Retina & `CoreImage` Blur
- **Konversi Koordinat (Krusial):** `VNRecognizedTextObservation.boundingBox` memakai sistem koordinat ternormalisasi `(0.0..1.0)` dengan titik pusat di **kiri-bawah (bottom-left)**, sedangkan `CGImage` dan SwiftUI memakai **kiri-atas (top-left)**.
  - Rumus wajib konversi ke piksel `CGImage`:
    - `x = box.origin.x * imageWidth`
    - `y = (1.0 - box.origin.y - box.height) * imageHeight`
    - `width = box.width * imageWidth`
    - `height = box.height * imageHeight`
- **Rendering Sensor (`CIGaussianBlur`):**
  - Tambahkan padding `4–6 px` di sekeliling `CGRect` target agar tepi huruf tertutup sempurna.
  - Terapkan `.clampedToExtent()` sebelum `CIGaussianBlur` (radius `max(14, 0,4 × tinggi kotak)` px; radius tetap membuat teks besar masih terbaca), lalu `.cropped(to: targetRect)` sebelum menempelkannya kembali di atas `CIImage` asli agar tidak muncul efek pudar transparan di pinggir kotak sensor.
- **Manajemen Memori:** Segera bebaskan buffer `CIImage` dan `CGImage` perantara setelah gambar final disalin ke `NSPasteboard` agar penggunaan RAM saat idle di Menu Bar tetap di bawah **50 MB**.