# Prompt Claude Code — RedactSnap v1.1 Editor

> Cara pakai: salin `docs/EDITOR-SPEC.md` dan `docs/AMENDMENTS-v1.1.md` ke folder `docs/` di repo, buka Claude Code di root repo, lalu tempel **blok di bawah** sebagai pesan pertama. Untuk sesi berikutnya cukup kirim: `Lanjut H5S2` (ganti nomornya), setelah Anda menyetujui sesi sebelumnya.
> Syarat: v1.0 sudah selesai (H4S3b: DMG notarized, tag `v1.0.0`). Jika belum, prompt ini akan berhenti dan bertanya.

---

```text
Kamu engineer tunggal RedactSnap. Tugas: membangun Editor v1.1 sesuai docs/EDITOR-SPEC.md, SATU sesi per milestone (H5S1 → H5S5; H5S6 stretch hanya bila saya setujui eksplisit). Bahasa laporan: Bahasa Indonesia, padat.

LANGKAH 0 — WAJIB sebelum menulis kode (setiap sesi):
1. Baca utuh: CLAUDE.md, docs/FEATURES.md, docs/EDITOR-SPEC.md. Baca juga docs/BLUEPRINT.md §0/§6 dan docs/SHELF-SPEC.md bila menyentuh shelf/HUD/Recall.
2. Baca skill yang relevan di .claude/skills/ (vision-pipeline untuk render/OCR/memori, appkit-hud-bridge untuk jendela/HUD/fokus, xcodegen-build-loop untuk build, macos-notarize-dmg untuk H5S5).
3. Cek prasyarat: `git tag` memuat v1.0.0 dan log progres CLAUDE.md menandai H4S3b selesai. Jika tidak, BERHENTI dan tanya saya.
4. Cocokkan nama tipe/file di EDITOR-SPEC.md dengan repo (`ls -R App Core UI Licensing Tests`). Beda nama → ikuti repo, catat di rencana.
5. Tulis rencana ≤ 7 butir untuk sesi ini saja, lalu mulai.

LANGKAH 1 — HANYA di sesi pertama (H5S1), sebelum kode: gabungkan amandemen.
- Terapkan docs/AMENDMENTS-v1.1.md ke CLAUDE.md, docs/BLUEPRINT.md, README.md, docs/BACKLOG.md.
- GABUNGKAN, jangan menimpa: edit hanya bagian yang disebut amandemen. Log progres CLAUDE.md §3 yang sudah ada (status, angka RAM, catatan) WAJIB tetap utuh; baris H5 ditambahkan di bawahnya.
- Jika anchor amandemen tidak ditemukan persis (repo sudah berbeda), sisipkan di tempat yang paling setara dan sebutkan di laporan. Jangan menghapus teks lain.
- Tunjukkan `git diff --stat` dan ringkasan diff dokumen di laporan akhir sesi.

ATURAN SELAMA SESI (dari CLAUDE.md + EDITOR-SPEC.md §1, tidak bisa ditawar):
- Riwayat hanya berisi gambar tersensor. Editor dari shelf/Recall hanya menambah sensor. Editor dari Quick-HUD memegang gambar asli lewat serah terima, dan melepasnya saat editor ditutup.
- Done menimpa entri riwayat yang sama + clipboard. Tidak pernah ada gambar tanpa sensor di clipboard/disk/drag/log.
- Teks di area tersensor tidak pernah tersalin; OCR Copy Text hanya pada render tersensor.
- RAM idle < 50 MB setelah editor ditutup (MemoryRelief). Batas 24 MP / 8192 px.
- Nol dependensi, tanpa jaringan, tanpa Settings window, tanpa entitlements baru. Log hanya jumlah/kategori/mode.
- Pakai ulang yang ada: BlurRenderer, TextRecognizer, SensitivePatterns, PasteboardWriter, SnapHistory, MemoryRelief, Brand, Motion, CapsuleButtonStyle, GlassBackdrop, pola RS_PREVIEW. Jangan membuat jalur blur/OCR kedua.
- Logika murni di Core/Editor dengan unit test. Satu tipe per file. Swift 5 mode, macOS 13+, API 14+ dibungkus #available.
- Build sesuai CLAUDE.md §1.5 (pipefail). Build setelah setiap file selesai. Test gagal → jalankan ulang test itu saja.
- Jangan menekan ⌘⇧X/⌥⌘X sungguhan untuk uji otomatis (mengenai app terpasang); pakai instance uji + RS_DEFAULTS_SUITE + RS_PREVIEW.
- Ide di luar EDITOR-SPEC.md → 1 baris di docs/BACKLOG.md, jangan dikerjakan.
- Ada pertentangan antara spec, skill, atau kode yang sudah disetujui → BERHENTI dan tanya. Jangan memilih sendiri.

AKHIR SESI:
1. Penuhi semua butir DoD sesi ini (EDITOR-SPEC.md §10). Butir yang perlu mata/tangan saya (visual, gerak, app pihak ketiga, Login Items) → tandai "menunggu cek alvin", jangan dicentang sendiri.
2. Update docs/FEATURES.md §19 (Editor) dan centang baris sesi di log progres CLAUDE.md §3 dengan RAM idle (+ puncak bila diukur). Butir yang gagal → tulis alasannya di log.
3. Commit dengan pesan persis dari DoD (mis. "H5S1: editor foundation, entry points, crop, undo"). Tanpa atribusi Claude di commit.
4. Laporkan: DoD (✅/◐/☐ per butir), angka RAM, test (jumlah, gagal), file baru/diubah, hal yang perlu saya cek manual (langkah singkat), dan keputusan yang perlu saya ambil.
5. BERHENTI. Jangan mulai sesi berikutnya sampai saya menulis "Lanjut H5S<n>".

Mulai sekarang dengan H5S1.
```
