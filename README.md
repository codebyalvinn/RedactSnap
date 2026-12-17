# RedactSnap

**Screenshot yang aman dibagikan, dalam satu shortcut.**
Tekan `⌘⇧X`, pilih area, dan RedactSnap otomatis memblur email, API key, nomor telepon, nomor kartu, dan alamat IP, lalu langsung menyalinnya ke clipboard. Semua diproses 100% di Mac Anda.

- Native macOS 13 Ventura+ · Universal Binary (Apple Silicon & Intel)
- Menu bar only (tanpa ikon Dock) · **belum dinotarisasi** (lihat "Instal" di bawah)
- Sekali beli $9.99 untuk 3 Mac, termasuk setiap update; tanpa langganan, tanpa akun

---

## Fitur v1.1

| Fitur | Keterangan |
|---|---|
| Global shortcut `⌘⇧X` | Bekerja dari aplikasi mana pun, tanpa izin Accessibility. |
| Seleksi area | Drag crosshair di layar mana pun; `Esc` untuk batal. |
| Auto-redact | OCR lokal (Apple Vision) + deteksi 5 kategori: email, API key/token (`sk-`, `ghp_`, `glpat-`, `AKIA`, `xoxb-`, `Bearer`, string acak ≥ 24 karakter), telepon, kartu kredit/debit (validasi Luhn), IPv4. Ditutup dengan Gaussian blur. |
| Auto-copy | Hasil langsung ada di clipboard; tinggal `⌘V`. |
| Quick-HUD | Pratinjau mengambang di pojok layar. Klik kotak teks mana pun untuk blur/unblur; clipboard ikut diperbarui. |
| Drag-out | Seret pratinjau langsung ke Slack, Chrome, Discord, WhatsApp, atau Finder. |
| Snap Shelf | Klik ikon menu bar: riwayat snap (terenkripsi, hapus otomatis) dalam deretan kartu yang di-scroll ke samping. Klik = salin ulang, drag = kirim ke app. |
| Recall HUD | `⌥⌘X` membuka lagi hasil terakhir; `←` `→` untuk menelusuri riwayat. |
| Editor | Ikon Edit atau `E`: crop, Blur/Pixelate/Solid Bar, Sensor Teks, salin teks tanpa bagian tersensor, pena, marker, panah, kotak, sorot, color picker, zoom. |
| Open at Login | Opsional, aktifkan dari `menu ›`. |

Rencana berikutnya: **v1.2 Snap Scroll** (belum dispesifikasikan). Ide lain: [`docs/BACKLOG.md`](docs/BACKLOG.md).

---

## Arsitektur privasi (100% lokal)

```
⌘⇧X ─► ScreenCaptureKit ─► Vision OCR ─► Regex + Luhn ─► CoreImage blur ─► NSPasteboard / HUD
        (area terpilih)     (on-device)    (in-memory)     (GPU lokal)       (RAM, lalu dilepas)
```

- **Tidak ada server.** OCR memakai `VNRecognizeTextRequest` on-device; tidak ada model atau API cloud.
- **Penyimpanan minimum dan terenkripsi.** Riwayat Snap Shelf disimpan sebagai hasil yang sudah diredaksi, dienkripsi AES-256-GCM dengan kunci Keychain khusus Mac ini, dan dihapus otomatis (default 1 jam; bisa dimatikan). Gambar asli tanpa sensor tidak pernah ditulis ke disk. File PNG sementara hanya dibuat saat drag-out dan dibersihkan.
- **Tidak ada telemetri.** Tanpa SDK analitik, crash reporter pihak ketiga, atau "phone home".
- **Satu-satunya request jaringan:** aktivasi lisensi, hanya saat Anda menekan **Activate**. Mengirim license key + label perangkat (nama Mac). Setelah aktif, app tidak pernah menghubungi internet lagi.
- **Izin minimum:** hanya Screen Recording. Tidak perlu Accessibility, Full Disk Access, atau jaringan masuk.
- Verifikasi sendiri: jalankan Little Snitch/LuLu, atau `nettop -p RedactSnap`. Lalu lintas hanya muncul saat aktivasi.

---

## Struktur proyek

```
RedactSnap/
├── project.yml              # satu-satunya sumber konfigurasi Xcode (XcodeGen)
├── App/                     # @main, AppDelegate, AppState, Info.plist (digenerate)
├── Core/Capture/            # izin, overlay seleksi area, ScreenCaptureKit
├── Core/Redaction/          # Vision OCR, SensitivePatterns (regex+Luhn), BlurRenderer
├── Core/Editor/             # (v1.1) model editor, undo, render, filter salin teks
├── UI/MenuBar/              # NSStatusItem
├── UI/SnapClipboard/        # Snap Shelf, flyout menu, Guide
├── UI/HUD/                  # NSPanel Quick-HUD, overlay toggle, drag-out
├── UI/Editor/               # (v1.1) jendela editor gaya Markup
├── UI/Permission/           # modal izin Screen Recording
├── Licensing/               # TrialCounter, LicenseProvider, LicenseWindow
├── Resources/               # Assets.xcassets (AppIcon)
├── Tests/                   # unit test regex, Luhn, konversi koordinat
├── docs/BLUEPRINT.md        # spesifikasi UX v1.0
├── docs/SHELF-SPEC.md       # Snap Shelf, Recall HUD, Genie drag (H4S3a)
├── docs/EDITOR-SPEC.md      # Editor v1.1 (H5S1–H5S6)
├── CLAUDE.md                # aturan eksekusi Claude Code
└── .claude/skills/          # 4 skill teknis (rujukan wajib)
```

---

## Build & run

### Prasyarat
- macOS 14+ untuk mengembangkan (app berjalan di 13.0+), Xcode versi terbaru.
- Akun Apple Developer (untuk sertifikat **Apple Development** dan **Developer ID Application**).
- `brew install xcodegen xcbeautify`

### 1. Bootstrap (sekali)
```bash
mkdir RedactSnap && cd RedactSnap
# salin project.yml, README.md, CLAUDE.md, docs/BLUEPRINT.md ke sini, lalu:
mkdir -p App Core/Capture Core/Redaction UI/MenuBar UI/HUD UI/Permission Licensing Resources/Assets.xcassets/AppIcon.appiconset Tests docs
for s in xcodegen-build-loop macos-vision-pipeline appkit-hud-bridge macos-notarize-dmg; do
  mkdir -p .claude/skills/$s
  sed '1{/^```/d}' /path/ke/$s.md > .claude/skills/$s/SKILL.md   # buang fence ``` nyasar di baris 1
done
git init && printf 'RedactSnap.xcodeproj/\nbuild/\n*.dmg\nDerivedData/\n.DS_Store\n' > .gitignore
```

### 2. Generate & build (Debug)
```bash
export RS_TEAM_ID=XXXXXXXXXX     # Team ID Anda; wajib, agar izin Screen Recording tidak reset tiap build
set -o pipefail
xcodegen generate && xcodebuild -scheme RedactSnap -configuration Debug -derivedDataPath build build | xcbeautify
open build/Build/Products/Debug/RedactSnap.app
```
Atau buka di Xcode: `xcodegen generate && open RedactSnap.xcodeproj`, pilih scheme **RedactSnap**, lalu `⌘R`.

> `.xcodeproj` adalah artefak hasil generate. Jangan diedit dan jangan di-commit; ubah `project.yml`.

### 3. Test
```bash
xcodebuild -scheme RedactSnap -configuration Debug -derivedDataPath build test | xcbeautify
```

### 4. Cek RAM idle (target < 50 MB)
```bash
footprint -p RedactSnap | grep -i "phys_footprint"
```
Ukur 10 dtk setelah HUD tertutup, setelah ≥ 10 kali redaksi berturut-turut.

### Instal (DMG tanpa notarisasi)
Rilis belum dinotarisasi Apple (membutuhkan Apple Developer Program berbayar). Buka `RedactSnap-1.1.0.dmg`, seret RedactSnap ke Applications. Saat pertama dibuka macOS menolak: buka **System Settings › Privacy & Security › Open Anyway**, lalu berikan izin Screen Recording. Catatan rilis: [`docs/RELEASE-1.1.0.md`](docs/RELEASE-1.1.0.md).

### 5. Rilis (notarized DMG, bila sudah punya Developer ID)
Ikuti `.claude/skills/macos-notarize-dmg/SKILL.md`. Ringkasnya: archive Release → export Developer ID → `xcrun notarytool submit --wait` → `xcrun stapler staple` → DMG → notarize + staple DMG.

### Troubleshooting izin
- Izin "hilang" setelah rebuild: build ditandatangani ad-hoc. Pastikan `RS_TEAM_ID` terisi.
- Reset izin saat menguji modal: `tccutil reset ScreenCapture com.redactsnap.app`

---

## Lanjutan pengembangan (untuk Claude Code)

Aturan, scope, dan status setiap sesi ada di `CLAUDE.md` (§3 Log progres). Ide baru → `docs/BACKLOG.md`.

## Lisensi & pembelian
- Trial: 20 redaksi gratis, lalu masukkan license key dari email pembelian lewat menu **Enter License Key…**.
- Pembayaran & license key: **[Polar](https://polar.sh)** (Merchant of Record). Aktivasi memanggil endpoint publik `POST https://api.polar.sh/v1/customer-portal/license-keys/activate`, jadi tidak ada API key rahasia di dalam app.
- Kode lisensi ada di balik protokol `LicenseProvider` (`Licensing/PolarLicenseProvider.swift`), sehingga provider bisa diganti dalam satu file.

© 2026 RedactSnap. Seluruh hak dilindungi.
