# Amandemen v1.1 — Editor (2026-12-15)

> Disetujui alvin 2026-12-15. Urutan rilis: **v1.0** (H4S3b notarisasi + DMG) → **v1.1 Editor** (H5S1–H5S5) → **v1.2 Snap Scroll** (backlog saja).
> Cara pakai: setiap blok = satu perubahan kecil. **Gabungkan, jangan menimpa.** Cari teks `ANCHOR` di file target; lakukan aksi (`SISIPKAN SETELAH`, `GANTI`, `TAMBAH DI AKHIR`). Jika anchor tidak ditemukan persis, sisipkan di tempat yang paling setara. Log progres yang sudah ada tidak boleh berubah selain penambahan baris.
> Salinan paket di `/mnt/project-files/redactsnap/` sudah memuat amandemen ini; repo alvin harus menggabungkannya sendiri (lewat `docs/EDITOR-PROMPT.md`).

---

## A. CLAUDE.md

### A1 — Sumber kebenaran (SISIPKAN SETELAH)
ANCHOR: `3. \`docs/SHELF-SPEC.md\` (Snap Shelf, Recall HUD, Genie drag; amandemen 2026-12-15)`
```markdown
4. `docs/EDITOR-SPEC.md` (Editor v1.1, H5S1–H5S6; amandemen v1.1 2026-12-15) — berlaku setelah tag `v1.0.0`
```
Lalu nomor `.claude/skills/*/SKILL.md` digeser menjadi 5.

### A2 — Scope (SISIPKAN SETELAH baris "Amandemen 2026-12-15 (disetujui alvin): …")
ANCHOR: `masuk scope v1.0**. Detail: \`docs/SHELF-SPEC.md\`.`
```markdown
- **Amandemen v1.1 (disetujui alvin 2026-12-15):** setelah tag `v1.0.0`, **Editor** masuk scope: crop, sensor manual (Blur/Pixelate/Solid Bar), salin teks (tanpa teks tersensor), anotasi ringan (panah, kotak, highlight, teks, nomor langkah). Detail dan DoD: `docs/EDITOR-SPEC.md`. Pin to screen + color picker = stretch (H5S6, butuh persetujuan eksplisit). Snap Scroll = v1.2, hanya di `docs/BACKLOG.md`.
- Larangan Pixelate/Solid Bar/anotasi di bawah **tetap berlaku untuk v1.0** dan dicabut hanya di dalam Editor v1.1 sesuai EDITOR-SPEC.md.
```

### A3 — Milestone (SISIPKAN SETELAH seluruh bagian "Hari 4 · Sesi 3b", sebelum `## 3. Log progres`)
```markdown
### Hari 5 · Sesi 1–5 — Editor v1.1 (amandemen v1.1, mulai setelah tag v1.0.0)
**Kerjakan & DoD:** `docs/EDITOR-SPEC.md` §10, satu sesi per milestone, berhenti dan minta persetujuan alvin di akhir setiap sesi.
- H5S1 Fondasi editor, pintu masuk (shelf/Quick-HUD/Recall), crop, undo
- H5S2 Sensor manual: Blur / Pixelate / Solid Bar
- H5S3 Salin teks (semua/seleksi) tanpa teks tersensor
- H5S4 Anotasi ringan
- H5S5 Kasus tepi, aksesibilitas, RAM, rilis 1.1.0 (DMG notarized)
- H5S6 STRETCH: Pin to screen, color picker (hanya bila disetujui)
```

### A4 — Log progres (TAMBAH baris di akhir tabel §3; baris lama jangan diubah)
```markdown
| H5S1 | ☐ | – | Editor: fondasi, pintu masuk, crop, undo (EDITOR-SPEC.md) |
| H5S2 | ☐ | – | Sensor manual Blur/Pixelate/Solid Bar |
| H5S3 | ☐ | – | Salin teks tanpa teks tersensor |
| H5S4 | ☐ | – | Anotasi ringan |
| H5S5 | ☐ | – | Polish, a11y, RAM, DMG 1.1.0 |
| H5S6 | ☐ | – | STRETCH: Pin, color picker |
```

---

## B. docs/BLUEPRINT.md

### B1 — §6 Di luar scope (TAMBAH DI AKHIR §6, setelah "Catatan amandemen 2026-12-15 …")
```markdown
Catatan amandemen v1.1 (2026-12-15): **Pixelate / Solid Bar** dan **anotasi/panah/teks** dipindah ke **Editor v1.1** (`docs/EDITOR-SPEC.md`), dikerjakan setelah v1.0 rilis. Untuk v1.0 keduanya tetap di luar scope.
```

### B2 — Peta rilis (TAMBAH bagian baru di akhir file)
```markdown
## 7. Peta rilis (amandemen v1.1, 2026-12-15)
| Versi | Isi | Status |
|---|---|---|
| v1.0 | Alur inti + Snap Shelf + Recall HUD + notarisasi/DMG (H4S3b) | berjalan |
| v1.1 | **Editor**: crop, Blur/Pixelate/Solid Bar manual, salin teks tanpa teks tersensor, anotasi ringan; stretch: pin, color picker | spesifikasi: `docs/EDITOR-SPEC.md` |
| v1.2 | **Snap Scroll** (capture bergulir) | backlog saja, belum dispesifikasikan |
```

---

## C. README.md

### C1 — Tabel fitur v1.0: tidak berubah.

### C2 — Baris "Belum ada di v1.0" (GANTI)
ANCHOR: `Belum ada di v1.0 (rencana v1.1+): gaya Pixelate/Solid Bar, onboarding multi-halaman, shortcut kustom.`
```markdown
Rencana berikutnya: **v1.1 Editor** (crop, sensor manual Blur/Pixelate/Solid Bar, salin teks tanpa teks tersensor, anotasi ringan; ikon Edit di Snap Shelf, Quick-HUD, dan Recall HUD) → **v1.2 Snap Scroll**. Belum direncanakan: onboarding multi-halaman, shortcut kustom. Detail: [`docs/EDITOR-SPEC.md`](docs/EDITOR-SPEC.md), [`docs/BLUEPRINT.md`](docs/BLUEPRINT.md) §6–§7.
```

### C3 — Struktur proyek (SISIPKAN dua baris)
SISIPKAN SETELAH ANCHOR `├── Core/Redaction/ …`:
```text
├── Core/Editor/             # (v1.1) model editor, undo, render, filter salin teks
```
SISIPKAN SETELAH ANCHOR `├── UI/HUD/ …`:
```text
├── UI/Editor/               # (v1.1) jendela editor gaya Markup
```
SISIPKAN SETELAH ANCHOR `├── docs/SHELF-SPEC.md …`:
```text
├── docs/EDITOR-SPEC.md      # Editor v1.1 (H5S1–H5S6)
```

### C4 — Lanjutan pengembangan (TAMBAH DI AKHIR bagian "Lanjutan pengembangan (untuk Claude Code)")
```markdown
**Setelah v1.0 (tag `v1.0.0`):** Editor v1.1. Tempel prompt dari [`docs/EDITOR-PROMPT.md`](docs/EDITOR-PROMPT.md) ke Claude Code; satu sesi per milestone (H5S1–H5S5), setiap sesi berhenti untuk persetujuan.
```

---

## D. docs/BACKLOG.md (TAMBAH DI AKHIR; buat file bila belum ada)
```markdown
- v1.2 Snap Scroll: capture area yang bergulir (scrolling screenshot). Belum dispesifikasikan; mulai setelah v1.1.0. (2026-12-15)
- v1.1 stretch bila H5S6 tidak disetujui: Pin to screen, color picker (spesifikasi di EDITOR-SPEC.md §10 H5S6).
```
