# RedactSnap v1.0 — Zero-Friction UX/UI Blueprint

> Sumber kebenaran scope v1.0. Apa pun yang tidak tertulis di sini = **di luar scope** (lihat §6).
> Detail teknis: `.claude/skills/` (macos-vision-pipeline, appkit-hud-bridge, xcodegen-build-loop, macos-notarize-dmg).

## 0. Prinsip
1. **Tiga langkah, nol jendela utama.** Tidak ada Dock icon, tidak ada main window, tidak ada Settings window.
2. **Aman secara default.** Semua pola sensitif langsung diblur. User hanya mengoreksi, tidak memilih.
3. **Clipboard selalu benar.** Isi `NSPasteboard` = persis yang terlihat di HUD, diperbarui di setiap toggle.
4. **Hening di jaringan.** Satu-satunya request jaringan = aktivasi lisensi saat user menekan tombol Aktivasi.

## 0b. Warna (selaras landing page)
Latar `#FBFBFD`, teks `#262629`, aksen tunggal biru `#3C85E2` (`Brand.blue`), biru muda `#C5D7F1` untuk semburat latar, hijau `#74CB79` untuk status berhasil, merah hanya untuk kotak yang diblur. Tanpa ungu/pink. Sumber tunggal: `UI/Shared/Brand.swift`.

## 1. Alur inti (3 langkah)

```
⌘⇧X ──► [1] Seleksi Area ──► [2] Auto-Redact + Auto-Copy ──► [3] Quick-HUD (koreksi / drag-out)
```

### Langkah 1 — Seleksi area
| Elemen | Spesifikasi |
|---|---|
| Pemicu | `⌘⇧X` global (Carbon hotkey) **atau** klik ikon menu bar → "Redact Area". |
| Overlay | 1 jendela borderless per `NSScreen`, level `.screenSaver`, dim hitam 25%, kursor crosshair. |
| Gestur | Drag = persegi panjang terang (tanpa dim) + label ukuran `W × H` pt di pojok kanan bawah seleksi. |
| Batal | `Esc`, klik kanan, atau seleksi < 8×8 pt. Tanpa suara, tanpa pesan. |
| Multi-display | Seleksi dikunci ke layar tempat drag dimulai (ASUMSI v1.0). |
| Capture | Overlay disembunyikan → ScreenCaptureKit area terpilih, resolusi Retina penuh, jendela milik RedactSnap dikecualikan via `SCContentFilter(... excludingApplications:)`. |

### Langkah 2 — Auto-Redact + Auto-Copy (tanpa UI, target < 1,0 dtk di Apple Silicon untuk area ≤ 1440p)
1. OCR Vision → regex 5 kategori (email, API key/token, telepon, kartu+Luhn, IPv4).
2. Token cocok → `CIGaussianBlur` (radius = max(14, 0,4 × tinggi kotak) px, padding 5 px) sesuai skill vision.
3. PNG final → `NSPasteboard.general` (tipe `.png` + `.tiff`).
4. Jika 0 temuan: tetap copy gambar asli; HUD menampilkan "No sensitive data detected".

### Langkah 3 — Floating Quick-HUD
```
┌──────────────────────────────────────────┐
│ ● 3 redacted · Copied ✓             [×]  │  ← header 28 pt, SF 12 semibold
│ ┌──────────────────────────────────────┐ │
│ │  [gambar pratinjau, aspect-fit]      │ │  ← maks 420×280 pt
│ │   ▓▓▓▓▓▓▓ (blur aktif, garis merah)   │ │
│ │   ┊ teks lain ┊ (garis putus abu)     │ │
│ └──────────────────────────────────────┘ │
│ Click a box to blur/unblur · Drag to app │ ← footer 11 pt, secondary
└──────────────────────────────────────────┘
```
| Aspek | Spesifikasi |
|---|---|
| Tampilan | Material `.hudWindow`, sudut 14 pt, border 0,5 pt, bezel 6 pt; Reduce Transparency → warna solid. |
| Ukuran | Lebar mengikuti rasio gambar (min 200 pt). Pratinjau maks 420×280 pt, potret sampai tinggi 440 pt. |
| Transisi | Hasil **yang sudah diblur** terbang dari area seleksi ke pratinjau (±0,46 dtk; clipboard sudah siap lebih dulu). |
| Drag keluar jendela | HUD menutup dengan efek Genie ke arah kursor. Drop gagal/`Esc` → HUD kembali; drop berhasil → HUD ditutup. |
| Reduce Motion | Tanpa terbang/Genie/pegas; hanya fade. |
| Posisi | Pojok kanan bawah layar yang memuat kursor, margin 20 pt; muncul dengan fade + slide 8 pt (0,18 dtk). |
| Panel | `NSPanel` non-activating sesuai skill appkit-hud-bridge (fokus app aktif tidak dicuri). |
| Kotak sensitif | Blur aktif, outline merah 1,5 pt. Klik → unblur (outline jadi putus-putus abu). |
| Kotak teks lain (per baris OCR) | Tidak diblur, outline putus-putus abu saat hover. Klik → blur. |
| Hit target | Minimal 12×12 pt; kotak kecil diperluas area kliknya, bukan visualnya. |
| Setiap toggle | Re-render CoreImage + tulis ulang pasteboard; header berkedip "Copied ✓". |
| Drag-out | Drag kartu gambar → PNG + file URL sementara (Slack, Chrome, Discord, WhatsApp, Finder). |
| Auto-dismiss | 8 dtk; dijeda saat hover/drag; `[×]` menutup segera. `⌘⇧X` baru menutup HUD lama. |
| Setelah tutup | Semua buffer gambar dilepas (target idle < 50 MB). File temp drag dihapus saat quit/launch berikutnya. |

## 2. Modal izin Screen Recording (1 layar, sekali)
Muncul hanya bila `CGPreflightScreenCaptureAccess() == false` saat `⌘⇧X` ditekan pertama kali (bukan saat launch).

```
┌───────────────────────────────────────────────┐
│            [ikon app 40pt]         │
│  RedactSnap needs Screen Recording access     │
│                                               │
│  To blur secrets, RedactSnap must see the     │
│  area you select. Here's exactly what happens:│
│   ✓ Only the area you drag is captured        │
│   ✓ Text recognition runs on this Mac (Apple  │
│     Vision). Nothing is uploaded, ever.       │
│   ✓ No account, no analytics, no tracking     │
│                                               │
│  macOS will ask you to restart RedactSnap     │
│  after you turn it on. That's normal.         │
│                                               │
│        [Not Now]     [Open System Settings]   │  ← default
└───────────────────────────────────────────────┘
```
Perilaku:
1. **Open System Settings** → `CGRequestScreenCaptureAccess()` lalu buka `x-apple.systempreferences:com.apple.preference.security?Privacy_ScreenCapture`.
2. Modal berganti state "Waiting for permission…" dan polling `CGPreflightScreenCaptureAccess()` tiap 1 dtk (maks 2 menit).
3. Saat `true` → tombol tunggal **Restart RedactSnap** (relaunch via `NSWorkspace.openApplication` + `NSApp.terminate`).
4. **Not Now** → tutup; ikon menu bar menampilkan titik kuning dan item "Grant Screen Recording…".

Semua teks UI, termasuk `NSScreenCaptureUsageDescription`, berbahasa Inggris (pasar global; diputuskan 14 Des 2026).

## 3. Menu bar (satu-satunya UI permanen)
Ikon: aset merek `MenuBarIcon` (PDF vektor, template; sebelumnya SF Symbol `eye.slash.fill`). **Amandemen 2026-12-15:** klik ikon membuka **Snap Shelf** (jendela kaca horizontal berisi kartu riwayat yang di-scroll ke samping) dengan tombol `menu ›` yang membuka flyout berisi: Redact Area `⌘⇧X` · Open Recall HUD `⌥⌘X` · Trial/Buy atau Enter License Key… · Auto-delete · Open at Login · Guide · About · Quit `⌘Q`. Spesifikasi lengkap: `docs/SHELF-SPEC.md`. (Sebelum H4S3a selesai, build masih memakai panel vertikal.)

**Riwayat terenkripsi** (disetujui user 2026-12-15, kini bagian v1.0):
- Setiap hasil redaksi disimpan; toggle di HUD memperbarui entri yang sama, jadi isinya selalu = clipboard.
- Penyimpanan: file terenkripsi AES-256-GCM (CryptoKit) di `~/Library/Caches/com.redactsnap.app/SnapClipboard`, kunci acak di Keychain (khusus Mac ini). Tanpa kunci = tidak menyimpan apa pun. Di RAM hanya metadata; thumbnail dibuat saat panel dibuka dan dilepas saat ditutup.
- Hapus otomatis (pilihan di panel, bukan Settings window): Don't keep · 5 / 15 / 30 menit · **1 jam (default)** · Saat app quit. Pembersih jalan tiap 30 dtk, saat panel dibuka, dan saat launch/quit. Maks 30 gambar.
- Hapus per gambar atau semua; Undo/Redo (⌘Z / ⇧⌘Z saat panel terbuka, 10 langkah). Yang jatuh dari tumpukan undo, kedaluwarsa, atau saat quit terhapus sungguhan.
- Tanpa jaringan, tanpa log isi gambar.

**Guide**: hover (±0,12 dtk) atau klik membuka jendela kaca kecil di kanan baris Guide (pindah ke kiri bila tidak muat di layar). Klik mengunci, klik lagi menutup.

## 4. Lisensi (minimum yang diperlukan untuk menjual)
- Trial: **20 redaksi gratis** (ASUMSI), counter di `UserDefaults`.
- Habis trial: `⌘⇧X` membuka jendela kecil "Enter License Key" (1 field + Buy + Activate).
- Aktivasi = 1 request HTTPS ke provider (lihat README §Lisensi); hasil disimpan lokal, tidak ada re-validasi berkala.
- Provider: **Polar** (diputuskan alvin, 13 Des 2026), di balik protokol `LicenseProvider`.

## 5. State & error
| Kondisi | Respons |
|---|---|
| Izin ditolak | Modal §2 (sekali), lalu titik kuning di ikon. |
| OCR gagal/timeout 3 dtk | **Tidak menyalin apa pun** (clipboard tidak diubah), HUD: "Couldn't read text. Nothing was copied." (outline oranye). |
| Area di atas jendela DRM/terproteksi | Gambar hitam dari sistem → tetap ditampilkan apa adanya. |
| Hotkey bentrok (registrasi gagal) | Item menu tetap jalan; tampilkan "⌘⇧X unavailable" di menu. |

## 6. Di luar scope v1.0 (jangan dibangun)
Pixelate / Solid Bar · onboarding multi-halaman · ubah shortcut · Settings window · simpan ke file (selain riwayat terenkripsi Snap Shelf) · anotasi/panah/teks · capture jendela/fullscreen/scroll · deteksi wajah/gambar · pola regex kustom · bahasa OCR selain en-US · auto-update (Sparkle) · telemetri apa pun.
→ Semua masuk backlog v1.1+.

Catatan amandemen 2026-12-15: riwayat terenkripsi, Recall HUD `⌥⌘X`, dan Open at Login (opt-in) dikeluarkan dari daftar ini dan masuk v1.0 (lihat `docs/SHELF-SPEC.md`).

Catatan amandemen v1.1 (2026-12-15): **Pixelate / Solid Bar** dan **anotasi/panah/teks** dipindah ke **Editor v1.1** (`docs/EDITOR-SPEC.md`), dikerjakan setelah v1.0 rilis. Untuk v1.0 keduanya tetap di luar scope.

## 7. Peta rilis (amandemen v1.1, 2026-12-15)
| Versi | Isi | Status |
|---|---|---|
| v1.0 | Alur inti + Snap Shelf + Recall HUD + DMG (H4S3b; tanpa notarisasi, belum ada Developer ID) | dirilis (tag `v1.0.0`) |
| v1.1 | **Editor**: crop, Blur/Pixelate/Solid Bar manual, salin teks tanpa teks tersensor, anotasi ringan; stretch: pin, color picker | spesifikasi: `docs/EDITOR-SPEC.md` |
| v1.2 | **Snap Scroll** (capture bergulir) | backlog saja, belum dispesifikasikan |
