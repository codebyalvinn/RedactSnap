# CLAUDE.md — RedactSnap v1.0

Anda adalah engineer tunggal untuk RedactSnap: utilitas menu bar macOS yang memblur data sensitif di screenshot secara otomatis, 100% lokal. Target: **v1.0 notarized DMG dalam 10 sesi (Hari 1 Sesi 1 s.d. Hari 4 Sesi 3b)**.

Sumber kebenaran, urut prioritas:
1. File ini (aturan + milestone)
2. `docs/BLUEPRINT.md` (scope & UX v1.0)
3. `docs/SHELF-SPEC.md` (Snap Shelf, Recall HUD, Genie drag; amandemen 2026-12-15)
4. `docs/EDITOR-SPEC.md` (Editor v1.1, H5S1–H5S6; amandemen v1.1 2026-12-15) — berlaku setelah tag `v1.0.0`
5. `docs/AMENDMENTS-v1.2.md` + `docs/NEXT-PROMPT.md` (Hari 6: audit, refactor, efisiensi, polish, web, rilis 1.1.0; 2026-12-16). Pintasan editor di §1.2 file ini menggantikan EDITOR-SPEC §3.1.
6. `.claude/skills/*/SKILL.md` (detail teknis wajib)

---

## 1. Aturan wajib (non-negotiable)

### 1.1 Rujuk skill sebelum menulis kode
Sebelum menyentuh area berikut, **baca skill-nya dulu** di sesi itu, dan ikuti angkanya persis (jangan menebak dari ingatan):

| Area | Skill |
|---|---|
| `project.yml`, struktur folder, perintah build | `.claude/skills/xcodegen-build-loop/SKILL.md` |
| Capture, OCR, regex, koordinat, blur, memori | `.claude/skills/macos-vision-pipeline/SKILL.md` |
| Menu bar, hotkey, HUD `NSPanel`, drag-out | `.claude/skills/appkit-hud-bridge/SKILL.md` |
| `Info.plist` privasi, signing, notarisasi, DMG | `.claude/skills/macos-notarize-dmg/SKILL.md` |

Jika skill dan file ini bertentangan, **berhenti dan tanyakan** ke user. Jangan memilih sendiri.

### 1.2 Scope terkunci
- Bangun **hanya** yang ada di `docs/BLUEPRINT.md` §1–§5 dan `docs/SHELF-SPEC.md`.
- **Amandemen 2026-12-15 (disetujui alvin):** riwayat terenkripsi (Snap Clipboard → Snap Shelf), Recall HUD `⌥⌘X`, Open at Login (opt-in), toast launch pertama, dan Genie drag dari shelf **masuk scope v1.0**. Detail: `docs/SHELF-SPEC.md`.
- **Amandemen v1.1 (disetujui alvin 2026-12-15):** setelah tag `v1.0.0`, **Editor** masuk scope: crop, sensor manual (Blur/Pixelate/Solid Bar), salin teks (tanpa teks tersensor), anotasi ringan (panah, kotak, highlight, teks, nomor langkah). Detail dan DoD: `docs/EDITOR-SPEC.md`. Pin to screen + color picker = stretch (H5S6, butuh persetujuan eksplisit). Snap Scroll = v1.2, hanya di `docs/BACKLOG.md`.
- Larangan Pixelate/Solid Bar/anotasi di bawah **tetap berlaku untuk v1.0** dan dicabut hanya di dalam Editor v1.1 sesuai EDITOR-SPEC.md.
- **Amandemen v1.2 (2026-12-16), catatan scope Editor sesuai yang sudah dibangun:**
  - **Keluar scope (permintaan alvin 2026-12-16):** alat teks label dan nomor langkah. Hapus semua sisanya (model, render, hit test, Guide, RS_PREVIEW, test). Jangan dibangun ulang tanpa permintaan eksplisit.
  - **Masuk scope (dibangun H5S2–H5S6):** pena privasi, Sensor Teks (pilih kata hasil OCR → disensor), salin teks, color picker (HEX/RGB, dari render tersensor), zoom editor (100–800%), pena dan marker anotasi. Pena/marker dikonfirmasi alvin 2026-12-16 (lihat log H6S0).
  - **Belum disetujui:** Pin to screen → `docs/BACKLOG.md`.
  - **Hari 6 tidak menambah fitur.** Hanya audit, refactor tanpa perubahan perilaku, efisiensi, polish UI/UX/a11y, web, dan rilis 1.1.0.
- **Pintasan editor aktual (menggantikan EDITOR-SPEC §3.1; diverifikasi ulang terhadap kode di H6S0):**
  | Aksi | Pintasan |
  |---|---|
  | Buka editor dari shelf/Recall | `E` (dan ikon Edit di shelf, Quick-HUD, Recall) |
  | Select | `V` |
  | Crop | `C` (`↩` terapkan, `Esc` batal) |
  | Kotak sensor / ganti gaya Blur → Pixelate → Solid Bar | `B` / `⇧B` |
  | Pena privasi | `X` |
  | Sensor Teks | `S` |
  | Salin teks (alat) / salin semua teks dari alat mana pun | `T` / `⇧⌘C` (`⌘A`, `⌘C` di dalam alat) |
  | Pena / marker | `P` / `M` |
  | Panah (`⇧` 45°) / kotak garis (`⇧` persegi) / sorot | `A` / `R` / `H` |
  | Color picker | `I` |
  | Warna anotasi | `1`–`5` |
  | Geser item terpilih | panah 1 px, `⇧`+panah 10 px |
  | Done / tutup | `⌘↩` / `⌘W` |
  | Salin gambar hasil (di luar alat teks) | `⌘C` |
  | Undo / redo | `⌘Z` / `⇧⌘Z` |
  | Zoom | pinch, ⌘/⌥ + gulir, `⌘+` `⌘−` `⌘0` (pas) `⌘1` (100%) |
  Bentrok yang diketahui: `P` = pena, sedangkan EDITOR-SPEC H5S6 memakai `P` untuk Pin. Bila Pin disetujui kelak, pilih pintasan lain.
- Dilarang: Pixelate/Solid Bar, onboarding multi-halaman, shortcut kustom, Settings window, simpan ke file selain riwayat terenkripsi, anotasi, mode capture lain, regex kustom, auto-update, telemetri (daftar lengkap di BLUEPRINT §6).
- Ide di luar scope → tulis 1 baris di `docs/BACKLOG.md`, lalu lanjutkan pekerjaan. Jangan diimplementasikan, bahkan "sekalian".
- Dilarang menambah dependensi SPM/CocoaPods/binary. v1.0 = **nol dependensi pihak ketiga** (hotkey via Carbon `RegisterEventHotKey`).

### 1.3 Anggaran RAM: idle < 50 MB
- Ukur: `footprint -p RedactSnap | grep -i phys_footprint`, 10 dtk setelah HUD tertutup, setelah ≥ 10 redaksi berturut-turut.
- Setelah HUD ditutup **tidak boleh** ada referensi tersisa ke `CGImage`/`CIImage`/`NSImage`/hasil OCR. HUD panel: `contentView = nil`, lalu lepas panel.
- `CIContext` dibuat lazy dengan `.cacheIntermediates: false`; panggil `clearCaches()` setelah render final.
- Pipeline berjalan di dalam `autoreleasepool`. Jangan menyimpan request Vision atau `SCStream` sebagai properti jangka panjang.
- Regresi > 50 MB = sesi **belum selesai**, apa pun progres lainnya.

### 1.4 Privasi & jaringan
- Kode jaringan **hanya** boleh ada di `Licensing/` dan hanya dipicu tombol Activate.
- Tanpa logging konten: dilarang mencetak teks hasil OCR atau string yang cocok regex ke log. Log hanya jumlah dan kategori (`os.Logger`, subsystem `com.redactsnap.app`).
- Tanpa entitlements (lihat `project.yml`). Jangan menambahkan `app-sandbox` atau `network.client`.

### 1.5 Siklus build hemat token
- Jangan pernah mengedit `RedactSnap.xcodeproj`. Semua perubahan lewat `project.yml` → `xcodegen generate`.
- Build standar (selalu dengan `pipefail`, agar error tidak tertelan `xcbeautify`):
  ```bash
  set -o pipefail; xcodegen generate && xcodebuild -scheme RedactSnap -configuration Debug -derivedDataPath build build | xcbeautify --quiet
  ```
- Test: ganti `build` dengan `test`. Saat memperbaiki test gagal, jalankan ulang hanya test itu (`-only-testing:RedactSnapTests/<Class>/<method>`).
- `RS_TEAM_ID` harus ter-set. Jika kosong, hentikan dan minta user mengisinya (signing ad-hoc membuat izin Screen Recording reset setiap build).

### 1.6 Konvensi kode
- Swift 5 mode, macOS 13.0 minimum. API 14+ wajib dibungkus `if #available(macOS 14, *)`.
- Semua UI di `@MainActor`. OCR + render di background (`Task.detached(priority: .userInitiated)`).
- Tanpa force-unwrap (`!`) di jalur capture → redact → pasteboard; gagal = fallback sesuai BLUEPRINT §5.
- Logika murni (regex, Luhn, konversi koordinat, rect padding) wajib bisa dites tanpa UI dan punya unit test di `Tests/`.
- Satu tipe per file; nama file = nama tipe.

### 1.7 Protokol per sesi
1. **Awal:** baca bagian milestone sesi ini + skill yang relevan. Tulis rencana ≤ 5 butir.
2. **Selama:** build setelah setiap file baru selesai; jangan menumpuk error.
3. **Akhir:** penuhi semua butir *Definition of Done* (DoD), lalu:
   - centang sesi di §3 "Log progres" (+ RAM idle terukur),
   - `git commit -m "H<x>S<y>: <ringkasan>"`.
   Jika ada butir DoD yang tidak tercapai, tulis alasannya di log. **Jangan** pindah ke sesi berikutnya diam-diam.

---

## 2. Milestone & Definition of Done

> DoD berlaku kumulatif: build bersih (0 error, 0 warning baru), test hijau, RAM idle < 50 MB di setiap akhir sesi.

### Hari 1 · Sesi 1 — Kerangka proyek & menu bar
**Kerjakan:** folder sesuai skill xcodegen + `UI/Permission/`; `App/RedactSnapApp.swift` (`@main` + `NSApplicationDelegateAdaptor`), `App/AppDelegate.swift`, `App/AppState.swift`; `UI/MenuBar/StatusItemController.swift` (menu BLUEPRINT §3, item trial = placeholder); `App/HotKeyManager.swift` (Carbon, `⌘⇧X` → callback); `Resources/Assets.xcassets` + AppIcon placeholder; `Tests/SmokeTests.swift`.
**DoD:**
- [x] `xcodegen generate` + build Debug sukses, 0 warning.
- [x] App jalan tanpa ikon Dock; ikon merek `MenuBarIcon` (sebelumnya `eye.slash.fill`) muncul di menu bar.
- [x] `⌘⇧X` dari Safari/Terminal/Finder memicu log `hotkey fired`; gagal registrasi → item menu "⌘⇧X unavailable".
- [x] `lipo -archs` pada binary Release berisi `x86_64 arm64` (`xcodebuild -scheme RedactSnap -configuration Release -derivedDataPath build CODE_SIGNING_ALLOWED=NO build`).
- [x] RAM idle baseline tercatat (harapan < 30 MB).

### Hari 1 · Sesi 2 — Izin Screen Recording & seleksi area
**Kerjakan:** `Core/Capture/PermissionGate.swift` (preflight/request/polling/relaunch); `UI/Permission/PermissionWindow.swift` (modal BLUEPRINT §2, 3 state: intro → waiting → restart); `Core/Capture/SelectionOverlayController.swift` + `SelectionView.swift` (1 window per layar, dim 25%, crosshair, label W×H, Esc/klik kanan/area < 8 pt = batal).
**DoD:**
- [x] Setelah `tccutil reset ScreenCapture com.redactsnap.app`, `⌘⇧X` → modal muncul **sekali**; Not Now → titik kuning + item "Grant Screen Recording…".
- [x] Izin diberikan → modal berganti ke tombol Restart → app relaunch → `⌘⇧X` langsung ke overlay.
- [x] Overlay muncul di semua layar; seleksi dikunci ke layar awal; hasil `CGRect` (koordinat global, pt) dicetak di log.
- [x] Tidak ada overlay yatim setelah Esc (cek `NSApp.windows.count` kembali ke baseline).

### Hari 2 · Sesi 1 — Capture ScreenCaptureKit
**Kerjakan:** `Core/Capture/ScreenCapturer.swift`: macOS 14+ `SCScreenshotManager.captureImage`, macOS 13 fallback `SCStream` single-frame; `SCContentFilter` mengecualikan jendela RedactSnap; `sourceRect` = seleksi, ukuran output = pt × `backingScaleFactor`. Sementara: hasil mentah → `Core/Redaction/PasteboardWriter.swift` (`.png` + `.tiff`).
**DoD:**
- [ ] Area 400×300 pt di layar Retina menghasilkan `CGImage` 800×600 px; di layar non-Retina 400×300 px.
- [ ] Overlay/HUD tidak ikut tertangkap.
- [ ] `⌘V` di Preview/Slack menempelkan gambar yang tajam (bukan buram akibat skala).
- [ ] Unit test konversi rect global→display-local (multi-monitor dengan origin negatif).

### Hari 2 · Sesi 2 — OCR Vision & deteksi pola
**Kerjakan:** `Core/Redaction/TextRecognizer.swift` (konfigurasi Vision persis skill, timeout 3 dtk); `Core/Redaction/SensitivePatterns.swift` (5 kategori + Luhn + heuristik entropi ≥ 24 karakter); `Core/Redaction/CoordinateMapper.swift` (rumus bottom-left→top-left dari skill); model `DetectedRegion { rect, category?, isRedacted }` (kategori nil = baris teks biasa).
**DoD:**
- [ ] `Tests/SensitivePatternsTests.swift`: ≥ 5 positif + ≥ 3 negatif per kategori (mis. `4111 1111 1111 1111` lolos, `4111 1111 1111 1112` gagal Luhn; `999.1.1.1` ditolak karena oktet > 255).
- [ ] `Tests/CoordinateMapperTests.swift`: box Vision `(0.1, 0.2, 0.3, 0.1)` pada 1000×500 → `(100, 350, 300, 50)`.
- [ ] Fixture PNG di `Tests/Fixtures/` (email, `sk-…`, kartu tes, IP) terdeteksi semua, bounding box level token, bukan seluruh baris.
- [ ] Tidak ada teks hasil OCR di log.

### Hari 3 · Sesi 1 — Blur CoreImage & pipeline penuh
**Kerjakan:** `Core/Redaction/BlurRenderer.swift` (padding, clamp → blur → crop → composite sesuai skill; radius = max(14, 0,4 × tinggi kotak) px, padding 5 px); `Core/Redaction/RedactionPipeline.swift` (capture → OCR → match → render → pasteboard, di `autoreleasepool`, background); `UI/HUD/QuickHUDPanel.swift` versi statis (gambar + header "N redacted · Copied ✓").
**DoD:**
- [ ] `⌘⇧X` → seleksi → gambar ter-redaksi di clipboard; tepi blur tegas, tidak ada halo transparan.
- [ ] Waktu seleksi-dilepas → clipboard siap < 1,0 dtk untuk area 1440×900 pt di Apple Silicon (log `os_signpost`).
- [ ] 0 temuan → gambar asli tetap disalin, HUD "No sensitive data detected".
- [ ] 10× redaksi berturut-turut → RAM idle kembali < 50 MB.

### Hari 3 · Sesi 2 — HUD interaktif: toggle & auto-dismiss
**Kerjakan:** `UI/HUD/HUDContentView.swift` (SwiftUI) + `RegionOverlayView.swift` (mapping px→pt pratinjau, hit target min 12 pt, outline merah/abu); toggle → re-render + tulis ulang pasteboard; `UI/HUD/HUDPresenter.swift` (posisi pojok kanan bawah layar kursor, fade/slide, auto-dismiss 8 dtk, jeda saat hover via `NSTrackingArea`, `[×]`, `⌘⇧X` baru menutup HUD lama).
**DoD:**
- [ ] Panel tidak mencuri fokus: mengetik di TextEdit tetap jalan saat HUD tampil.
- [ ] Klik kotak sensitif → unblur, klik lagi → blur; `⌘V` di app lain selalu sama dengan tampilan HUD.
- [ ] Klik baris teks biasa → ikut diblur.
- [ ] HUD tidak hilang selama kursor di atasnya; hilang 8 dtk setelah kursor keluar.
- [ ] HUD tampil di Space mana pun dan di atas app fullscreen.

### Hari 4 · Sesi 1 — Drag-out, lisensi, state error
**Kerjakan:** `UI/HUD/DragSourceView.swift` (`NSViewRepresentable` + `NSDraggingSource`, PNG + file URL temp, auto-dismiss dikunci selama drag, bersihkan temp saat launch/quit); `Licensing/TrialCounter.swift` (20 redaksi); `Licensing/LicenseProvider.swift` (protokol) + `Licensing/PolarLicenseProvider.swift` (lihat §4); `Licensing/LicenseWindow.swift` (field + Buy + Activate); menu menampilkan sisa trial / "Licensed ✓"; semua baris BLUEPRINT §5.
**DoD:**
- [ ] Drag ke Slack (desktop), Chrome (Gmail compose), Discord, WhatsApp, Finder → semua menerima gambar ter-redaksi.
- [ ] Trial berkurang per redaksi sukses (bukan per batal); habis → `⌘⇧X` membuka LicenseWindow.
- [ ] Aktivasi: key valid → "Licensed ✓" tersimpan dan bertahan setelah restart; key salah/limit → pesan error jelas; offline → "Check your connection", tanpa crash.
- [ ] `nettop`/LuLu: tidak ada lalu lintas jaringan selain saat menekan Activate.
- [ ] Unit test `TrialCounter` + parsing respons `LicenseProvider` (JSON fixture, tanpa jaringan).

### Hari 4 · Sesi 2 — Polish UI
**Kerjakan:** HUD dengan `NSVisualEffectView` `.hudWindow`, sudut ~14 pt, border 0,5 pt semi-transparan, bayangan lembut, ikut Light/Dark dan Reduce Transparency (fallback warna solid); animasi masuk/keluar slide + fade (hormati Reduce Motion); hover di kotak deteksi; header dan `[×]` memakai SF Symbols + tipografi sistem; menu bar berikon template SF Symbol dengan sisa trial; modal izin dan `LicenseWindow` bergaya macOS modern.
**Batasan:** perilaku fungsional dan teks tidak berubah, tanpa dependensi baru.
**DoD:**
- [ ] Build bersih, test hijau, RAM idle < 50 MB.
- [ ] Tangkapan layar Light/Dark disetujui user.

### Hari 4 · Sesi 3a — Snap Shelf, Recall HUD, Genie drag (amandemen 2026-12-15)
**Kerjakan:** semua isi `docs/SHELF-SPEC.md` §1–§7: shelf horizontal menggantikan panel vertikal, fade blur tepi, flyout `menu ›`, label kartu, keyboard, Recall HUD `⌥⌘X`, drag dari shelf dengan Genie ke kursor dan Genie terbalik ke ikon menu bar saat drop gagal (pakai ulang `GenieAnimator`/`GenieGeometry`), Open at Login, toast launch pertama, format riwayat v2 (nama app di payload terenkripsi).
**DoD:** daftar `docs/SHELF-SPEC.md` §8 (termasuk RAM idle Release ≤ 45 MB).

### Hari 4 · Sesi 3b — Hardening, notarisasi, DMG (sebelumnya H4S3)
**Kerjakan:** audit RAM & leak (Instruments Leaks, 1 run 5 menit); uji slice Intel (`arch -x86_64 build/.../RedactSnap.app/Contents/MacOS/RedactSnap`); AppIcon final; build Release → sign → notarize → staple → DMG sesuai skill `macos-notarize-dmg`.
**DoD:**
- [ ] Instruments Leaks: 0 leak di jalur pipeline/HUD; RAM idle final < 50 MB (catat angka).
- [ ] Slice x86_64 jalan end-to-end (Rosetta) tanpa crash.
- [ ] `spctl -a -vvv -t install RedactSnap-1.0.0.dmg` → `accepted, source=Notarized Developer ID`.
- [ ] `xcrun stapler validate` sukses untuk `.app` dan `.dmg`.
- [ ] Smoke test di user macOS baru (atau VM macOS 13): unduh DMG → buka tanpa peringatan Gatekeeper → modal izin → redaksi → drag-out.
- [ ] `docs/BACKLOG.md` terisi semua ide v1.1 yang tertunda; tag `git tag v1.0.0`.

### Hari 5 · Sesi 1–5 — Editor v1.1 (amandemen v1.1, mulai setelah tag v1.0.0)
**Kerjakan & DoD:** `docs/EDITOR-SPEC.md` §10, satu sesi per milestone, berhenti dan minta persetujuan alvin di akhir setiap sesi.
- H5S1 Fondasi editor, pintu masuk (shelf/Quick-HUD/Recall), crop, undo
- H5S2 Sensor manual: Blur / Pixelate / Solid Bar
- H5S3 Salin teks (semua/seleksi) tanpa teks tersensor
- H5S4 Anotasi ringan
- H5S5 Kasus tepi, aksesibilitas, RAM, rilis 1.1.0 (DMG; **tanpa notarisasi** selama belum ada Developer ID, lihat log H4S3b)
- H5S6 STRETCH: Pin to screen, color picker (hanya bila disetujui)

### Hari 6 · Fase 0–5 — Audit, refactor, efisiensi, polish, web, rilis 1.1.0 (amandemen v1.2)
**Prompt:** `docs/NEXT-PROMPT.md`. Satu fase per sesi; berhenti dan minta persetujuan alvin di akhir setiap fase. Commit berprefix `H6S<n>:`. Tanpa push/tag/unggah tanpa izin.
DoD kumulatif: build 0 warning baru, semua test hijau, RAM idle Release < 50 MB (target ≤ 45 MB), tanpa dependensi baru, tanpa log konten, entitlements kosong, format riwayat v2 tidak berubah.

- **H6S0 Audit read-only.** DoD: `docs/AUDIT-H6.md` berisi temuan P0–P3 (file:baris + bukti), baseline RAM (launch, 12 redaksi, 10× editor, color picker + zoom), puncak editor, latensi median/p90 (3 ukuran), CPU idle, tabel utang tercatat, daftar keputusan alvin. Tidak ada perubahan kode.
- **H6S1 Refactor aman.** DoD: amandemen v1.2 tergabung; sisa teks label/nomor langkah terhapus; nol force-unwrap/`try!`/`as!` di jalur capture → pasteboard → editor Done; file Swift ≤ 400 baris (kecuali beralasan); logika murni terekstrak + test baru; per commit RAM idle ≤ baseline + 1 MB; tanpa perubahan perilaku/teks/visual.
- **H6S2 Efisiensi.** DoD: `docs/PERF-H6.md` (sebelum/sesudah per perubahan); RAM idle ≤ 45 MB setelah 12 redaksi dan setelah 10× editor + color picker + zoom; puncak editor layar penuh tidak naik dari H5S1 (151 MB, batas 180 MB); latensi 1440×900 tidak naik; CPU idle 0,0%; Leaks 5 menit penuh: 0 leak dari kode sendiri.
- **H6S3 UI/UX polish.** DoD: tanpa warna literal di luar `Brand.swift`; VoiceOver/Reduce Motion/Reduce Transparency/Increase Contrast/keyboard diperiksa Light & Dark; multi-monitor, Space lain, fullscreen, ikon status tersembunyi; tabel kasus tepi (EDITOR-SPEC §8, BLUEPRINT §5) di FEATURES.md; Guide memakai pintasan aktual; `docs/UX-PROPOSALS-H6.md` (hanya yang disetujui dikerjakan).
- **H6S4a–c Web (`../web`).** DoD di `../web/CLAUDE.md` §5 M5 (amandemen W4).
- **H6S4b-A0–A6 Web, cerita scroll + animasi demo** (antrean setelah H6S4a disetujui; mengisi H6S4b, permintaan alvin 2026-12-16). Prompt dan DoD: `docs/WEB-ANIMATION-PROMPT.md`. Satu milestone per sesi; H6S4c sesudah H6S4b-HF.
- **H6S4b-HF Perbaikan tangan** (antrean berikutnya, permintaan alvin 2026-12-16). Prompt dan DoD: `docs/HAND-FIX-PROMPT.md`, Opsi A (SVG prosedural, tanpa dependensi baru), fase F1–F4; berhenti dan minta persetujuan alvin setelah F1, F2, F3. Menggantikan §3.2 bagian Hand.tsx dan baris tangan §3.5 di WEB-ANIMATION-PROMPT.
- **H6S5 Rilis 1.1.0 (menutup H5S5).** DoD: DoD H5S5 kecuali notarisasi; `MARKETING_VERSION 1.1.0`; DMG universal + SHA-256; `spctl` dicatat apa adanya; entitlements kosong, runtime flag ada; checklist smoke test untuk alvin; `docs/RELEASE-1.1.0.md`; tag `v1.1.0` hanya dengan izin alvin.

---

## 3. Log progres
| Sesi | Status | RAM idle | Catatan |
|---|---|---|---|
| H1S1 | ✅ | 13 MB | Signed Debug build & test hijau, build via Xcode MCP sukses, Release universal, `⌘⇧X` → `hotkey fired`. |
| H1S2 | ✅ | 15 MB | 15 test hijau. Terverifikasi: modal sekali, Not Now, izin → overlay, Esc/klik kanan/< 8 pt batal, rect global, tanpa overlay yatim, crosshair, RAM setelah 12 overlay (overlay pakai CALayer; `draw(_:)` menahan 151 MB). Preflight di-cache per proses → polling lewat proses anak (`ScreenAccessProbe`). Tertunda: uji multi-layar (butuh monitor eksternal). |
| H2S1 | ✅ | 21 MB | 23 test hijau, 0 warning. Retina (SCScreenshotManager & SCStream): 400×300 pt → 800×600 px. Uji user: `⌘V` sesuai dari 10×10 pt sampai fullscreen. Tertunda: layar non-Retina (baru unit test), fallback di VM macOS 13. |
| H2S2 | ✅ | 17 MB | 36 test hijau, 0 warning; OCR belum tersambung ke app (H3S1). Temuan: (1) Vision kadang menghapus spasi setelah label (mis. `Contact:email`) sehingga kotak token melebar ke kata sebelah, arah aman; (2) **OCR pertama makan 20 dtk** (muat model), berikutnya 0,1–0,6 dtk: harus diatasi di H3S1 karena timeout 3 dtk akan menyalin gambar tanpa sensor. |
| H3S1 | ✅ | 34 MB | 46 test hijau. 30 redaksi nyata: 219–478 ms (sampai 2876×1796 px), RAM stabil 10 dtk setelah HUD tutup (butuh `LSEnvironment MallocLargeCache=0`) dan TIFF LZW. Warm-up OCR saat launch. Radius = max(14, 0,4 × tinggi kotak). OCR gagal/timeout → tidak menyalin apa pun. |
| H3S2 | ◐ | 36 MB | 57 test hijau, 0 warning. Terverifikasi otomatis: ketikan tetap masuk saat HUD tampil, klik unblur/blur (clipboard = awal setelah blur ulang), klik baris biasa, tidak hilang selama hover, hilang ±8 dtk, tampil di atas app fullscreen. Belum: cek user di TextEdit, pindah Space, outline hover. |
| H4S1 | ◐ | 37 MB | 72 test hijau, 0 warning, Release universal. Terverifikasi otomatis (sandbox): trial habis → jendela lisensi, key salah → pesan error, aktivasi nyata → bertahan setelah restart; drag ke drop target uji menerima PNG + file; HUD bertahan selama drag; drag diblokir selama render toggle. Belum: drag ke Slack/Gmail/Discord/WhatsApp/Finder, cek `nettop`/LuLu oleh user. **Wajib sebelum rilis:** `organization_id` + URL checkout Polar produksi (Release sekarang sengaja tanpa konfigurasi lisensi). |
| H4S2 | ◐ | 40 MB | Polish UI, putaran 2: bezel HUD 6 pt dan lebar mengikuti rasio, transisi terbang, Genie saat drag (irisan Core Animation, tanpa API privat), modal izin + lisensi kaca. 79 test hijau, 0 warning. Uji terotomasi: toggle, Esc/drop gagal → HUD kembali, drop berhasil → tertutup, 12 redaksi. Instance uji memakai `RS_DEFAULTS_SUITE` dan dipicu lewat menu agar tidak mengenai app yang terpasang. Palet disamakan dengan landing page (`Brand.swift`, aksen biru muda, tanpa ungu). Tambahan: panel menu bar kaca menggantikan NSMenu, Snap Clipboard (terenkripsi, hapus otomatis, undo/redo) dan Guide; 96 test hijau, RAM 48 MB setelah 16 redaksi (Debug, margin tipis). Menunggu persetujuan user; belum dilihat: Reduce Motion, HUD gagal OCR, drag ke app pihak ketiga. |
| H4S3a | ◐ | 45 MB | Snap Shelf (scroll horizontal + roda mouse, fade tepi, label kartu + nama app di payload v2 terenkripsi, keyboard), flyout `menu ›`, Recall HUD `⌥⌘X`, Genie drag ke kursor + Genie terbalik ke ikon menu bar, Open at Login (`SMAppService`, default off), toast launch pertama. 122 test hijau, 0 warning, Release universal. Terverifikasi otomatis di instance uji: scroll mouse, ← → ↩ ⌫ ⌘Z, flyout ↓, drop berhasil/gagal (shelf kembali, clipboard utuh), Recall. Revisi UI setelah uji user: Genie drag/gagal-drop kini ke/dari ikon menu bar, tepi shelf = distorsi kartu melengkung + kabur progresif (menggantikan fade tepi), bingkai pilihan kaca semi-transparan. RAM 45 MB (diukur sebelum revisi UI ini; ukur ulang) (build Release-uji, 12 redaksi + 10× buka/tutup; ditambah `MemoryRelief`). **Belum:** Open at Login nyata (hanya unit test), cek visual Genie terbalik oleh user, Reduce Motion, multi-monitor. |
| H4S3b | ◐ | 46 MB | Konfigurasi Polar produksi (org ID + checkout) di Release; AppIcon (usulan saya: mata dicoret putih di kotak biru bergradien, tunggu persetujuan); `RedactSnap-1.0.0.dmg` universal, ditandatangani Apple Development, **tanpa notarisasi** (user tidak punya Developer ID berbayar; keputusan user 2026-12-15) → DoD `spctl Notarized`, `stapler`, dan "tanpa peringatan Gatekeeper" **tidak dapat dipenuhi**; README menjelaskan Open Anyway. Leaks (build Release-uji, ±2,5 mnt, 12 redaksi + 10× shelf): 6 leak / 336 B, semuanya 3 `CFData` 20 B dari framework sistem, konstan, bukan dari kode kita; belum 5 menit penuh. Slice x86_64 di Rosetta: jalan end-to-end tanpa crash (12 redaksi tersimpan), RAM 150 MB di Rosetta (angka native Intel tidak terukur; Mac Intel nyata tidak tersedia). RAM native arm64 Release-uji 46 MB. Belum: smoke test di Mac/VM bersih (Gatekeeper, modal izin), aktivasi lisensi produksi dengan key asli. |
| H5S1 | ◐ | 47 MB | Editor: pintu masuk (shelf/Quick-HUD/Recall), mode live+committed, crop, undo/redo, Done menimpa entri + clipboard, Cancel dengan strip konfirmasi, serah terima live, fokus kembali, menu Edit sementara, `SnapHistory.replace`. 159 test hijau. Terverifikasi otomatis (instance uji, pipeline nyata): alur HUD→Edit→Cancel, shelf `E`→Done, crop+undo+Done→clipboard. RAM Release-uji arm64: idle 47 MB setelah 10× buka-crop-Done; editor terbuka di layar penuh 99 MB (puncak 151 MB ≤ 180). **Menunggu cek alvin:** tampilan, ikon Edit di shelf/HUD/Recall, fokus (TextEdit), Space lain; ⌘C/⌘V di text field baru relevan di H5S4; tangkapan 5K dan layar kedua belum diuji; jalan OCR-gagal menunggu H5S2. Tambahan di sesi ini: Genie HUD/Recall ke pojok kanan-bawah, Genie buka/tutup shelf, ikon brand lines4. |
| H5S2 | ✅ | 38 MB | Kotak Blur/Pixelate/Solid Bar + pena privasi + **Sensor Teks** (pilih kata hasil OCR → disensor, satu kotak per baris, satu langkah undo; di samping pena privasi), pilih/pindah/ubah ukuran/hapus. Tombol: `B` kotak, `⇧B` ganti gaya, `X` pena privasi, `S` Sensor Teks. Gaya terakhir diingat (UserDefaults). Tes hijau termasuk OCR nyata end-to-end. Uji manual alvin lulus (2026-12-16). RAM Release-uji preview editor + semua alat + OCR, 12 dtk setelah tutup: 38 MB (angka dengan tangkapan nyata besar: lihat H5S1, 47 MB). Sisa: jalur OCR-gagal di HUD dipindah ke H5S5. |
| H5S3 | ◐ | 38 MB | Alat Salin Teks (T): OCR pada gambar yang sudah tersensor + filter kotak sensor, seleksi kata, Copy All/⌘C/⌘A. Tes OCR nyata hijau (kata tersensor tidak tersalin). Belum dicek alvin pada tangkapan layar nyata. `⇧⌘C` menyalin semua teks dari alat mana pun (membaca dulu bila perlu); area tersensor dihitung di `EditorState.coveredRectsRelativeToCrop` (ditest: kotak toggle-off tidak menutupi, crop, manual, pena privasi). Pintasan: salin teks = `T` (spec: `S`, dipakai Sensor Teks). Menunggu cek alvin pada tangkapan teks nyata. |
| H5S4 | ◐ | – | Anotasi: pena (P), marker (M), panah `A` (⇧ 45°), kotak garis `R` (⇧ persegi), sorot `H` (multiply 0,35); warna 1–5, pilih/pindah/hapus, panah keyboard geser 1 px (⇧ 10; coalesce 0,5 dtk), semua undoable; ukuran dari sisi pendek gambar. **Teks label dan nomor langkah dihapus atas permintaan alvin (2026-12-16)** (keluar dari scope). Lebar minimum jendela 720→940. Test hijau. Menunggu uji interaktif alvin; RAM Release-uji belum diukur.
| H5S5 | ☐ | – | Polish, a11y, RAM, DMG 1.1.0 |
| H5S6 | ◐ | – | Color picker saja, atas permintaan eksplisit alvin (2026-12-16): alat `I`/ikon pipet, lup 9×9 piksel + HEX/RGB, klik menyalin `#RRGGBB` atau `rgb(r, g, b)` (format diingat), sampel dari render tersensor (Solid Bar terbaca `#262629`). Tes sampling hijau. Pin to screen belum. Menunggu cek alvin; RAM penuh belum diukur (render resolusi penuh ditahan selama alat aktif). **Zoom editor** (atas permintaan alvin): pinch, ⌘/⌥ + gulir, ⌘+ ⌘− ⌘0 (pas) ⌘1 (100%), kontrol di status bar; 100%–800% dari ukuran asli, geser dengan gulir; pratinjau beralih ke resolusi penuh saat diperbesar. Tes geometri + dokumen hijau. |
| H6S0 | ✅ | 45 MB | Audit baca-saja (`docs/AUDIT-H6.md`): P0 1, P1 4, P2 11, P3 6. Baseline Release-uji arm64: launch 26 MB, 12 redaksi 45 MB, 10× editor 48 MB, color picker + zoom 48 MB; halaman padat teks 69 MB; puncak editor 221 MB; latensi median 400×300 pt 307 ms, 1440×900 pt 538 ms (padat 1848 ms); CPU idle 0,0%. **Keputusan alvin 2026-12-16:** OCR gagal = tetap tidak menyalin apa pun + tombol Edit di HUD (Fase 3); P0-1 dan `get-task-allow` diperbaiki di Fase 1; batas RAM < 50 MB berlaku juga untuk halaman padat mulai Fase 2; pena dan marker resmi masuk scope; limit 3 Mac per lisensi. Uji manual dilaporkan selesai oleh alvin, tanpa rincian per butir. |
| H6S1 | ✅ | 45 MB | Amandemen v1.2 tergabung; `docs/WEB-ANIMATION-PROMPT.md` masuk antrean setelah H6S4a. P0-1 diperbaiki (geser keyboard dituntaskan sebelum setiap perubahan, undo, dan render) + 6 test. `get-task-allow` hilang dari Release (entitlements kosong, universal, runtime flag ada); **DMG 1.0.0 lama masih memuatnya**. Kode mati, menu Edit sementara, dan pengukur jeda Genie dihapus; 0 force-unwrap; satu jalur OCR; satu tipe per file; file terbesar 388 baris (sebelumnya 679). 233 test hijau, 0 warning kode. RAM Release-uji: 12 redaksi 45 MB, 10× editor 49 MB, color picker + zoom 49 MB. Latensi median: 400×300 pt 302 ms, 1440×900 pt 552 ms (+2,7%); halaman padat: uji A/B build lama/baru tanpa beda di luar variasi antar-run. |
| H6S2 | ◐ | 38 MB | `docs/PERF-H6.md`. RAM idle 45 → 37–39 MB (12 redaksi), halaman padat 69 → 48 MB, setelah editor + color picker + zoom 48 → 42–43 MB; puncak editor 221 → 166–169 MB; latensi median 1440×900 pt 538 → 376 ms, 400×300 pt 307 → 258 ms; CPU idle 0,0%; 0 leak dalam skenario 5 menit. Blur per kotak, encode paralel, overlay HUD ringan, `MallocSpaceEfficient`, timer kedaluwarsa sekali jalan. Unit test kini terpisah dari preferensi dan riwayat asli. 236 test hijau, 0 warning kode. **Tidak tercapai:** halaman padat 1,6 dtk (Vision sendiri ±1,15 dtk); 7 hitch > 1 frame dalam 10× buka-tutup shelf (60 Hz, Instruments menempel). Uji manual Fase 1 dinyatakan lulus oleh alvin 2026-12-16. |
| H6S3 | ◐ | 34 MB | Tombol Edit di HUD saat OCR gagal; editor menolak menyalin sebelum ada sensor manual (diuji di app nyata). Semua warna di `Brand.swift`; varian Increase Contrast; label dan aksi VoiceOver; Guide memuat pintasan editor. Diperbaiki: ukuran marker lewat Select, pola berspasi di Salin Teks, pemberitahuan gagal simpan riwayat, posisi dan tombol Recall untuk snap kecil. Checklist + kasus tepi: FEATURES.md §20. RAM Release-uji: ringan 34 MB, padat 40 MB, setelah editor + picker + zoom 41 MB; puncak editor 167 MB. 246 test hijau, 0 warning kode. Usulan U1 (biru teks/tombol `#2F6FC6`, ≥ 4,5:1), U2, U5, U6 disetujui alvin dan dikerjakan 2026-12-16 (247 test); U3, U4 di BACKLOG. Menunggu alvin: VoiceOver, Reduce Motion, multi-monitor, Space/fullscreen, ikon tersembunyi. |
| H6S4a | ✅ | – | Web: `site.ts` v1.1 (`notarized: false`), section Features + Download dengan langkah Open Anyway (dialog dan tombol dicek di macOS 26.2), klaim notarized/"Nothing is kept" dihapus, biru `#2F6FC6`. Build/lint/typecheck hijau; audit di `../web/docs/AUDIT-H6S4a.md`. JS 178,2 KB dari anggaran 180 KB. Belum di-push: **situs live masih mengklaim notarized.** Alvin: tampilan masih dasar, dirombak di A1–A6. |
| H6S4b | ◐ | – | A0–A6 selesai dibangun (di-push 2026-12-16): semua adegan 4.0–4.11 + sandbox editor; JS first-load 175,3 KB, `out/` 1,78 MB, CLS 0. Belum lulus: long task CPU 4× sampai 84 ms (batas 50). Belum diukur: Lighthouse, fps GPU, Safari, Firefox, VoiceOver. Rincian: `../web/README.md`. |
| H6S4b-HF | ◐ | – | Web: tangan SVG berbasis rangka terpasang di demo pintasan dan Recall (F1–F4 tanpa berhenti, izin alvin 2026-12-16). Menunggu penilaian bentuk oleh alvin dan cek Safari. Long task CPU 4× masih di atas 50 ms (72 ms). |
| H6S4 tambahan | ◐ | – | Web 2026-12-17: checkout baru (lembar order, embed Polar 0.6.1, `/thanks`) dan diagram segitiga pengganti tangan (`../web/docs/CHECKOUT-PROMPT.md`, `REACH-DIAGRAM-PROMPT.md`). Belum: pembayaran sandbox dan Success URL oleh alvin, Safari/Firefox/ponsel. |
| H6S4c | ◐ | – | Web: SEO/OG/JSON-LD diperiksa, checklist `../web/docs/POLAR-TEST.md`. Lighthouse desktop 100/100/100/100; mobile Performance 56–86 di mesin sibuk (target 95 belum tercapai), lainnya 100. Catatan: `../web/docs/CATATAN-ALVIN.md`. Belum: uji bayar sandbox dan produksi oleh alvin. |
| H6S5 | ◐ | 35 MB | `docs/RELEASE-1.1.0.md`. DMG 1.1.0 universal, ad-hoc, entitlements kosong, tanpa path/email/Team ID (simbol kini dipotong: `DEPLOYMENT_POSTPROCESSING`). `spctl`: rejected (diharapkan). 247 test hijau, 0 warning kode. App dari DMG jalan di arm64 dan Rosetta (RAM 35/32 MB 25 dtk setelah launch, 0 leak, 0 koneksi). Uji update: build ad-hoc berikutnya tidak bisa membaca kunci riwayat tanpa dialog Keychain. Belum: smoke test dan aktivasi key asli oleh alvin, Leaks 5 menit + latensi ulang setelah H6S3. Terbit 2026-12-17 atas izin alvin: GitHub Releases, tag `v1.1.0`, tombol Download di web. |
| H6S5 tambahan | ◐ | – | 1.1.1: isi jendela lisensi mengambang (animasi latar berulang menular ke tata letak; juga di modal izin dan editor). `docs/RELEASE-1.1.1.md`. 247 test hijau. Terbit 2026-12-18 atas izin alvin. |

---

## 4. Celah yang diketahui di skill (jangan menebak)
- **`macos-notarize-dmg`**: teks terpotong setelah perintah `archive`. Untuk langkah setelahnya, pakai urutan minimum ini dan **tanya user** untuk nama sertifikat & profil keychain:
  ```bash
  xcodebuild -exportArchive -archivePath build/RedactSnap.xcarchive -exportPath build/export -exportOptionsPlist ExportOptions.plist   # method = developer-id
  ditto -c -k --keepParent build/export/RedactSnap.app build/RedactSnap.zip
  xcrun notarytool submit build/RedactSnap.zip --keychain-profile RS_NOTARY --wait && xcrun stapler staple build/export/RedactSnap.app
  hdiutil create -volname RedactSnap -srcfolder build/export/RedactSnap.app -ov -format UDZO build/RedactSnap-1.0.0.dmg
  codesign -s "Developer ID Application: <NAMA> (<TEAM>)" --timestamp build/RedactSnap-1.0.0.dmg
  xcrun notarytool submit build/RedactSnap-1.0.0.dmg --keychain-profile RS_NOTARY --wait && xcrun stapler staple build/RedactSnap-1.0.0.dmg
  ```
- **`xcodegen-build-loop`**: blok kode di akhir tidak ditutup; perintah build di §1.5 file ini sudah mencakupnya.
- **Lisensi = Polar (keputusan final user).** Skill menyebut Lemon Squeezy; abaikan bagian itu (LS tutup 31 Mar 2027). Buat `Licensing/PolarLicenseProvider.swift` yang memenuhi protokol `LicenseProvider`: `POST https://api.polar.sh/v1/customer-portal/license-keys/activate`, body JSON `key`, `organization_id`, `label` (nama Mac), tanpa header auth. Simpan `id` aktivasi dari respons. 403 = key dicabut/limit aktivasi, 404 = key tidak dikenal, 422 = input salah. Uji dengan `https://sandbox-api.polar.sh`. `organization_id` dan URL checkout (tombol Buy) **minta ke user**, jangan dikarang.
- **macOS 13**: `SCScreenshotManager` baru ada di macOS 14, jadi fallback `SCStream` wajib dan wajib diuji (VM macOS 13).
- **Notarisasi tidak tersedia** (keputusan alvin 2026-12-15: belum ada Developer ID berbayar). DMG 1.0.0 dan 1.1.0 ditandatangani Apple Development tanpa notarisasi; `spctl` akan menolak. Jangan mengklaim "notarized" di mana pun (app, README, web). Langkah notarisasi tetap di atas untuk kelak.
- **Rilis tanpa sertifikat (keputusan alvin 2026-12-16):** menggantikan "ditandatangani Apple Development" di butir notarisasi untuk DMG 1.1.0. Sertifikat itu memuat email pribadi, jadi DMG memakai tanda tangan ad-hoc (`codesign -s - --options runtime`); arm64 tetap butuh minimal ad-hoc. Jangan membagikan DMG 1.0.0 lama. Build Debug lokal tetap memakai sertifikat. Wajib di H6S5: `codesign -dvv` tanpa baris `Authority` dan tanpa email di binary maupun DMG; uji pembaruan dari satu build ad-hoc ke build berikutnya (izin Screen Recording kemungkinan diminta lagi, akses kunci riwayat di Keychain belum diuji). Dialog Gatekeeper ad-hoc sudah dicek di macOS 26.2: sama dengan versi bersertifikat.
- **Lisensi (alvin 2026-12-16):** berlaku selamanya dan mencakup setiap update. Domain web untuk beberapa bulan ke depan: `redactsnap.getnimbus.cloud`.
- **OCR gagal (keputusan alvin 2026-12-16):** tidak menyalin apa pun (sama dengan BLUEPRINT §5 dan log H3S1); HUD mendapat tombol Edit sesuai EDITOR-SPEC §2.3, dikerjakan di H6S3.
- **Polar produksi** terkonfigurasi di Release (H4S3b) tetapi aktivasi dengan key asli belum diuji. Activation limit di produk Polar = 3 Mac (dikonfirmasi alvin 2026-12-16), sama dengan klaim web.
- **Build universal:** beri `-destination 'generic/platform=macOS'` saat build Release. Tanpa itu, Xcode di mesin ini hanya membangun arm64 (H6S0).
