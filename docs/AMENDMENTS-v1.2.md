# Amandemen v1.2 — Hari 6: audit, refactor, efisiensi, polish, web, rilis 1.1.0 (2026-12-16)

> Disusun dari log progres CLAUDE.md repo (sampai H5S6, 2026-12-16). Tidak ada fitur baru.
> **Cara pakai: gabungkan, jangan menimpa.** Setiap blok = satu perubahan. Cari teks `ANCHOR` di file target, lalu lakukan aksinya (`SISIPKAN SETELAH`, `GANTI`, `TAMBAH DI AKHIR`). Anchor tidak ditemukan persis → sisipkan di tempat paling setara dan sebutkan di laporan. Baris log progres yang sudah ada **tidak boleh** diubah atau dihapus.
> Bagian A–C diterapkan di Fase 1 (H6S1). Bagian W diterapkan di Fase 4a (H6S4a) pada `../web/CLAUDE.md`.

---

## A. CLAUDE.md (app)

### A1 — Sumber kebenaran (SISIPKAN SETELAH)
ANCHOR: `4. \`docs/EDITOR-SPEC.md\` (Editor v1.1, H5S1–H5S6; amandemen v1.1 2026-12-15) — berlaku setelah tag \`v1.0.0\``
```markdown
5. `docs/AMENDMENTS-v1.2.md` + `docs/NEXT-PROMPT.md` (Hari 6: audit, refactor, efisiensi, polish, web, rilis 1.1.0; 2026-12-16). Pintasan editor di §1.2 file ini menggantikan EDITOR-SPEC §3.1.
```
Lalu nomor `.claude/skills/*/SKILL.md` digeser menjadi 6.

### A2 — Scope (SISIPKAN SETELAH baris "Larangan Pixelate/Solid Bar/anotasi di bawah …")
ANCHOR: `dicabut hanya di dalam Editor v1.1 sesuai EDITOR-SPEC.md.`
```markdown
- **Amandemen v1.2 (2026-12-16), catatan scope Editor sesuai yang sudah dibangun:**
  - **Keluar scope (permintaan alvin 2026-12-16):** alat teks label dan nomor langkah. Hapus semua sisanya (model, render, hit test, Guide, RS_PREVIEW, test). Jangan dibangun ulang tanpa permintaan eksplisit.
  - **Masuk scope (dibangun H5S2–H5S6):** pena privasi, Sensor Teks (pilih kata hasil OCR → disensor), salin teks, color picker (HEX/RGB, dari render tersensor), zoom editor (100–800%), pena dan marker anotasi. Catatan: EDITOR-SPEC §11 sebelumnya menyebut freehand dan zoom > fit di luar scope; untuk pena/marker konfirmasi alvin dicatat di log H6S0.
  - **Belum disetujui:** Pin to screen → `docs/BACKLOG.md`.
  - **Hari 6 tidak menambah fitur.** Hanya audit, refactor tanpa perubahan perilaku, efisiensi, polish UI/UX/a11y, web, dan rilis 1.1.0.
```

### A3 — Pintasan editor aktual (SISIPKAN SETELAH blok A2)
```markdown
- **Pintasan editor aktual (menggantikan EDITOR-SPEC §3.1; diverifikasi ulang terhadap kode di H6S0):**
  | Aksi | Pintasan |
  |---|---|
  | Buka editor dari shelf/Recall | `E` (dan ikon Edit di shelf, Quick-HUD, Recall) |
  | Select | `V` (verifikasi di kode) |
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
  | Undo / redo | `⌘Z` / `⇧⌘Z` |
  | Zoom | pinch, ⌘/⌥ + gulir, `⌘+` `⌘−` `⌘0` (pas) `⌘1` (100%) |
  Bentrok yang diketahui: `P` = pena, sedangkan EDITOR-SPEC H5S6 memakai `P` untuk Pin. Bila Pin disetujui kelak, pilih pintasan lain.
```

### A4 — Milestone Hari 6 (SISIPKAN SETELAH bagian "Hari 5 · Sesi 1–5 — Editor v1.1", sebelum `## 3. Log progres`)
```markdown
### Hari 6 · Fase 0–5 — Audit, refactor, efisiensi, polish, web, rilis 1.1.0 (amandemen v1.2)
**Prompt:** `docs/NEXT-PROMPT.md`. Satu fase per sesi; berhenti dan minta persetujuan alvin di akhir setiap fase. Commit berprefix `H6S<n>:`. Tanpa push/tag/unggah tanpa izin.
DoD kumulatif: build 0 warning baru, semua test hijau, RAM idle Release < 50 MB (target ≤ 45 MB), tanpa dependensi baru, tanpa log konten, entitlements kosong, format riwayat v2 tidak berubah.

- **H6S0 Audit read-only.** DoD: `docs/AUDIT-H6.md` berisi temuan P0–P3 (file:baris + bukti), baseline RAM (launch, 12 redaksi, 10× editor, color picker + zoom), puncak editor, latensi median/p90 (3 ukuran), CPU idle, tabel utang tercatat, daftar keputusan alvin. Tidak ada perubahan kode.
- **H6S1 Refactor aman.** DoD: amandemen v1.2 tergabung; sisa teks label/nomor langkah terhapus; nol force-unwrap/`try!`/`as!` di jalur capture → pasteboard → editor Done; file Swift ≤ 400 baris (kecuali beralasan); logika murni terekstrak + test baru; per commit RAM idle ≤ baseline + 1 MB; tanpa perubahan perilaku/teks/visual.
- **H6S2 Efisiensi.** DoD: `docs/PERF-H6.md` (sebelum/sesudah per perubahan); RAM idle ≤ 45 MB setelah 12 redaksi dan setelah 10× editor + color picker + zoom; puncak editor layar penuh tidak naik dari H5S1 (151 MB, batas 180 MB); latensi 1440×900 tidak naik; CPU idle 0,0%; Leaks 5 menit penuh: 0 leak dari kode sendiri.
- **H6S3 UI/UX polish.** DoD: tanpa warna literal di luar `Brand.swift`; VoiceOver/Reduce Motion/Reduce Transparency/Increase Contrast/keyboard diperiksa Light & Dark; multi-monitor, Space lain, fullscreen, ikon status tersembunyi; tabel kasus tepi (EDITOR-SPEC §8, BLUEPRINT §5) di FEATURES.md; Guide memakai pintasan aktual; `docs/UX-PROPOSALS-H6.md` (hanya yang disetujui dikerjakan).
- **H6S4a–c Web (`../web`).** DoD di `../web/CLAUDE.md` §5 M5 (amandemen W4).
- **H6S5 Rilis 1.1.0 (menutup H5S5).** DoD: DoD H5S5 kecuali notarisasi; `MARKETING_VERSION 1.1.0`; DMG universal + SHA-256; `spctl` dicatat apa adanya; entitlements kosong, runtime flag ada; checklist smoke test untuk alvin; `docs/RELEASE-1.1.0.md`; tag `v1.1.0` hanya dengan izin alvin.
```

### A5 — Log progres (TAMBAH baris di akhir tabel §3; baris lama jangan diubah)
```markdown
| H6S0 | ☐ | – | Audit read-only (docs/AUDIT-H6.md) |
| H6S1 | ☐ | – | Gabung amandemen v1.2 + refactor aman |
| H6S2 | ☐ | – | Efisiensi (docs/PERF-H6.md) |
| H6S3 | ☐ | – | UI/UX polish, a11y, multi-monitor, kasus tepi |
| H6S4a | ☐ | – | Web: fakta, copy, halaman download |
| H6S4b | ☐ | – | Web: demo v1.1 |
| H6S4c | ☐ | – | Web: Polar sandbox, SEO, Lighthouse |
| H6S5 | ☐ | – | Rilis 1.1.0 (tanpa notarisasi), menutup H5S5 |
```

### A6 — Celah yang diketahui (TAMBAH DI AKHIR §4)
```markdown
- **Notarisasi tidak tersedia** (keputusan alvin 2026-12-15: belum ada Developer ID berbayar). DMG 1.0.0 dan 1.1.0 ditandatangani Apple Development tanpa notarisasi; `spctl` akan menolak. Jangan mengklaim "notarized" di mana pun (app, README, web). Langkah notarisasi tetap di atas untuk kelak.
- **Perilaku OCR gagal belum konsisten:** BLUEPRINT §5 (salin gambar asli + HUD oranye) vs log H3S1 (tidak menyalin apa pun) vs EDITOR-SPEC (HUD → editor, Done nonaktif sampai ada ≥ 1 sensor manual). Keputusan alvin dicatat di log H6S0; sampai itu, jangan diubah.
- **Polar produksi** terkonfigurasi di Release (H4S3b) tetapi aktivasi dengan key asli belum diuji. Activation limit di produk Polar harus sama dengan klaim jumlah Mac di web.
```

---

## B. docs/EDITOR-SPEC.md

### B1 — Catatan di bawah judul (SISIPKAN SETELAH baris judul `# RedactSnap — Spesifikasi v1.1: Editor …`)
```markdown
> **Amandemen v1.2 (2026-12-16):** pintasan aktual ada di CLAUDE.md (blok "Pintasan editor aktual") dan menggantikan §3.1. Alat teks label (`T` lama) dan nomor langkah (`N`) dihapus dari scope. `T` kini = salin teks; Sensor Teks = `S`. Zoom editor, pena, marker, pena privasi, Sensor Teks, dan color picker sudah dibangun (lihat log H5S2–H5S6). Pin to screen belum disetujui.
```

### B2 — §11 Di luar scope (GANTI)
ANCHOR: `simpan ke file/Export · bentuk bebas (pen/freehand) · panah melengkung · font/ukuran kustom · zoom kanvas > fit ·`
```markdown
simpan ke file/Export · panah melengkung · font/ukuran kustom · teks label · nomor langkah · pin to screen (belum disetujui) ·
```
(Pena/marker dan zoom keluar dari daftar ini karena sudah dibangun; konfirmasi pena/marker dicatat di log H6S0.)

---

## C. docs/BACKLOG.md (TAMBAH DI AKHIR)
```markdown
- Pin to screen (EDITOR-SPEC H5S6): belum disetujui; bila disetujui, pintasan bukan `P` (dipakai pena). (2026-12-16)
- Teks label dan nomor langkah di editor: dihapus atas permintaan alvin 2026-12-16. Jangan dibangun ulang tanpa permintaan.
- Notarisasi + Developer ID: menunggu keputusan alvin (biaya Apple Developer Program). Setelah ada, jalankan langkah CLAUDE.md §4 untuk 1.1.x.
```

---

## W. ../web/CLAUDE.md (diterapkan di H6S4a)

### W1 — Lokasi dokumen app (GANTI semua rujukan)
Folder sekarang bersebelahan: `~/Documents/RedactSnap.dev/RedactSnap` (app) dan `~/Documents/RedactSnap.dev/web`. Di `../web/CLAUDE.md` dan `../web/README.md`, ganti `../CLAUDE.md` → `../RedactSnap/CLAUDE.md`, `../README.md` → `../RedactSnap/README.md`, `../docs/` → `../RedactSnap/docs/`. Tambahkan `../RedactSnap/docs/FEATURES.md` sebagai sumber fakta fitur. Aturan §0.1 menjadi: "Jangan sentuh proyek app. Semua kerja di `web/`; folder `../RedactSnap` hanya dibaca."

### W2 — §0.3 Klaim (GANTI seluruh butir 3)
```markdown
3. **Klaim yang boleh ditulis (v1.1, amandemen 2026-12-16):** auto-blur ⌘⇧X untuk 5 kategori (email, API key/token, telepon, kartu lolos Luhn, IPv4) dengan OCR on-device Apple Vision; Quick HUD (klik untuk blur/unblur, drag-out); Snap Shelf (riwayat terenkripsi lokal) dan Recall HUD ⌥⌘X; Editor: crop, Blur/Pixelate/Solid Bar manual, pena privasi, Sensor Teks, salin teks tanpa teks tersensor, anotasi (pena, marker, panah, kotak, sorot), color picker, zoom; Open at Login (opt-in); nol telemetri, nol server, satu-satunya request jaringan = aktivasi lisensi saat Activate ditekan; hanya izin Screen Recording; Universal Binary; macOS 13+; 20 redaksi gratis; $9.99 sekali bayar via Polar. "Hardened Runtime" hanya bila `codesign -dv` pada build rilis menunjukkan flag runtime.
   **Dilarang:** "notarized", "verified by Apple", "no security warning" (DMG belum notarized; lihat `site.ts` `notarized`), pin to screen, teks label, nomor langkah, scroll capture, export ke file, shortcut kustom, deteksi wajah, OCR selain Inggris, auto-update, "AI", testimoni/angka unduhan palsu, logo pelanggan palsu.
```

### W3 — §2.1 Warna (GANTI baris `accent` dan `indigo`)
```markdown
| `accent` / `accent-hover` | `#3C85E2` / `#3577CC` (dark `#5B9BF0`) | CTA utama, link (sama dengan `Brand.swift` app; keputusan alvin 2026-12-15) |
```
Baris `indigo` dihapus beserta semua pemakaiannya; gradien memakai `#3C85E2 → #5B9BF0` atau `#C5D7F1`. Logo/ikon dari `public/brand/` (lines4), bukan glyph `eye.slash.fill`.

### W4 — §5 Milestone (TAMBAH DI AKHIR §5)
```markdown
### M5: Selaras v1.1 (Hari 6, H6S4a–c; prompt di `../RedactSnap/docs/NEXT-PROMPT.md` Fase 4)
Pertahankan UI dan integrasi Polar yang sudah ada; perbaiki, jangan membangun ulang.
- **H6S4a Fakta & copy:** `site.ts` (versi 1.1.0, fitur, pintasan ⌘⇧X/⌥⌘X/E, alat editor, `notarized: false`); audit klaim per section; warna/logo; halaman Download jujur (langkah Open Anyway yang diverifikasi, versi macOS yang diuji, SHA-256 opsional lewat `NEXT_PUBLIC_DMG_SHA256`); FAQ. DoD: grep klaim terlarang bersih, build/lint/typecheck hijau.
- **H6S4b Demo v1.1:** 6 langkah (seleksi → auto-blur → Quick HUD interaktif → Snap Shelf + Genie → Recall → Editor sandbox); hanya transform/opacity; fallback mobile/reduced-motion. DoD: tanpa long task > 50 ms, keyboard + `aria-pressed`, 375/768/1440, CLS 0.
- **H6S4c Polar & kualitas:** alur sandbox end-to-end (checkout → key → aktivasi app sandbox → limit), checklist uji produksi untuk alvin (tanpa pembelian nyata oleh agen); SEO/OG/JSON-LD (`softwareVersion` 1.1.0, harga 9.99 USD); Lighthouse mobile Perf ≥ 95, A11y/BP/SEO 100; 0 request pihak ketiga; tanpa deploy.
Commit: `H6S4a:` / `H6S4b:` / `H6S4c:`.
```

### W5 — §7 Celah & asumsi (GANTI butir pertama dan TAMBAH)
GANTI butir `Resources/Assets.xcassets belum ada …` dengan:
```markdown
- AppIcon final (lines4) sudah ada di app dan di `public/brand/`. Jangan lagi memakai glyph `eye.slash.fill` sebagai logo.
```
TAMBAH DI AKHIR §7:
```markdown
- DMG belum notarized (tidak ada Developer ID). Halaman Download wajib menjelaskan Open Anyway; tidak boleh ada klaim notarized sampai `spctl` menghasilkan `source=Notarized Developer ID`.
- Situs live saat ini: https://redactsnap.getnimbus.cloud/ (cek `NEXT_PUBLIC_SITE_URL` sama dengan domain yang dipakai alvin).
- Jumlah Mac per lisensi (default 3) menunggu konfirmasi alvin dan harus sama dengan activation limit di Polar.
```
