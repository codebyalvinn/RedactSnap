# RedactSnap — Spesifikasi H4S3a: Snap Shelf, Recall HUD, Genie drag

> Disetujui alvin 2026-12-15. Menggantikan panel vertikal Snap Clipboard (FEATURES.md §10–§11).
> Preview interaktif (acuan visual, bukan kode): https://claude.ai/artifact/5syWigSR2kKBZTEW7eLmHU
> Urutan prioritas dokumen tetap: CLAUDE.md → docs/BLUEPRINT.md → file ini → `.claude/skills/`.
> Jika file ini bertentangan dengan skill, berhenti dan tanya user.

## 0. Ringkasan perubahan

| Bagian | Sekarang (a8f6873) | Menjadi |
|---|---|---|
| Klik ikon menu bar | Panel kaca vertikal 320 pt: daftar riwayat + seluruh menu | **Snap Shelf**: jendela kaca horizontal 540 pt berisi kartu snap yang di-scroll ke samping; tombol `menu ›` di kanan atas |
| Menu lain | Baris di panel yang sama | **Flyout terpisah** di samping shelf, dibuka hover atau klik `menu ›` |
| Riwayat dari keyboard | Tidak ada | **Recall HUD** lewat `⌥⌘X` |
| Drag dari shelf | Tidak ada | Drag kartu ke app lain + **Genie** ke kursor; drop gagal → **Genie terbalik** dari kursor ke ikon menu bar |
| Launch at login | Tidak ada | Toggle **Open at Login** (`SMAppService`) di flyout, default **off** |
| Launch pertama | Tidak ada tanda | Toast sekali: shortcut + tombol Open at Login |
| Dihapus | Header Undo/Redo/lencana, baris "Licensed ✓" | Undo lewat toast + `⌘Z`; status lisensi pindah ke About |

## 1. Snap Shelf (jendela utama ikon menu bar)

### 1.1 Tata letak
```
            [👁]  ← status item
┌──────────────────────────────────────────────────────┐
│ 5 snaps · auto-delete 1 h                    menu ›  │ ← header 22 pt, SF 12
│ ┌──────────────┐ ┌──────────────┐ ┌─────░░░░░░░░░░░  │
│ │  thumbnail   │ │  thumbnail   │ │     ░ fade blur  │ ← kartu 226×150 pt, gap 14
│ │●3 redacted·Slack·Just now│ │ … │      ░░░░░░░░░░░  │ ← label di dalam kartu
│ └──────────────┘ └──────────────┘ └─────░░░░░░░░░░░  │
└──────────────────────────────────────────────────────┘
```
| Aspek | Spesifikasi |
|---|---|
| Panel | Pakai ulang `MenuPanel` (`.nonactivatingPanel`, level `.popUpMenu`, boleh key tanpa mengaktifkan app). Lebar 540 pt, padding 14/16/16 pt, sudut 18 pt, border 0,5–1 pt. |
| Posisi | Tengah horizontal di bawah status item, 8 pt di bawah menu bar; dijepit ke `visibleFrame` layar. Ikon tersembunyi (notch) → pojok kanan atas layar utama (perilaku `MenuPanelController` sekarang). |
| Header | Kiri: "N snaps · auto-delete 1 h" (sekunder, SF 12). Saat ada penghapusan: "Snap deleted · **Undo ⌘Z**" selama 5 dtk. Kanan: tombol `menu ›`. |
| Kartu | 226×150 pt, sudut 10 pt, ring 1 pt border; kartu terpilih ring 2 pt aksen biru. Gambar `aspectFill` dengan latar terang. |
| Label kartu (wajib) | Kapsul di bawah kartu, di dalam gambar: titik status (merah = ada redaksi, abu = bersih, hijau = baru disalin) + "N redacted" / "Clean" + "· App · usia". Latar kapsul semi-opaque agar terbaca di atas gambar apa pun. |
| Hover kartu | Kartu naik 2 pt; muncul tombol Copy dan Delete (26×26 pt) di pojok kanan atas. |
| Klik kartu | Salin ulang ke clipboard (PNG + TIFF, `PasteboardWriter.payload(fromPNG:)`), label berganti "Copied ✓" 1,4 dtk. Shelf tetap terbuka. |
| Kosong | "No recent snaps. Press ⌘⇧X to redact an area." setinggi kartu. Mode *Don't keep*: "Snap history is off." |
| Tutup | Klik di luar, `Esc`, klik ikon lagi, pindah Space, mulai seleksi baru. Isi dilepas saat tutup (aturan RAM sekarang tetap berlaku). |

### 1.2 Scroll horizontal
- SwiftUI `ScrollView(.horizontal)` + `LazyHStack(spacing: 14)`. macOS 14+: `.scrollTargetBehavior(.viewAligned)` agar berhenti rapi di tepi kartu, dibungkus `if #available(macOS 14, *)`. macOS 13: tanpa snapping.
- Trackpad: swipe dua jari horizontal bawaan.
- **Mouse biasa**: roda vertikal harus menggeser horizontal. Pasang `NSEvent.addLocalMonitorForEvents(matching: .scrollWheel)` selama shelf terbuka. Jika `abs(deltaY) > abs(deltaX)` dan event di dalam shelf, geser `NSScrollView.contentView` sejauh `deltaY` (kali 10 bila `hasPreciseScrollingDeltas == false`). Lepas monitor saat shelf ditutup.
- Scroller disembunyikan.

### 1.3 Fade blur tepi
- Overlay 110 pt di tepi kanan bila masih ada isi di kanan; tepi kiri bila sudah di-scroll (> 4 pt). Hilang di ujung. Posisi scroll dipantau via `NSView.boundsDidChangeNotification` dari clip view.
- Implementasi: `NSVisualEffectView` dengan **`blendingMode = .withinWindow`** (wajib; `.behindWindow` memblur desktop, bukan kartu), `material = .hudWindow` atau sama dengan latar panel, dimasking `CAGradientLayer` (transparan → opaque, 0 → 70%).
- `pointerEvents`: overlay tidak menangkap klik (`hitTest` mengembalikan nil).
- **Reduce Transparency**: ganti dengan gradien linear transparan → warna latar solid panel (tanpa blur).

### 1.4 Keyboard (saat shelf key)
| Tombol | Aksi |
|---|---|
| `←` `→` | Pindah kartu terpilih, auto-scroll agar terlihat |
| `↩` | Salin kartu terpilih |
| `⌫` | Hapus kartu terpilih (masuk tumpukan undo yang sudah ada) |
| `⌘Z` / `⇧⌘Z` | Undo / redo hapus (logika `SnapHistory` tetap) |
| `Esc` | Tutup shelf (dan flyout) |
| `⌘⇧X` | Tutup shelf lalu mulai seleksi |

### 1.5 Flyout `menu ›`
- `MenuPanel` kedua, lebar 248 pt, di **kanan** shelf dengan jarak 8 pt, rata atas; pindah ke kiri bila tidak muat. Pakai ulang logika hover/kunci/debounce Guide di `MenuPanelController`: hover 0,12 dtk membuka, keluar dari tombol **dan** flyout 0,25 dtk menutup, klik mengunci, klik lagi melepas.
- Isi (atas → bawah):
  1. Redact Area `⌘⇧X`
  2. Open Recall HUD `⌥⌘X`
  3. — pemisah —
  4. Trial: N of 20 left + tombol **Buy** (hanya saat trial) / "Enter License Key…" (hanya saat belum berlisensi)
  5. Auto-delete [pilihan sekarang ▾] (menu pilihan yang sudah ada)
  6. Open at Login [switch]
  7. — pemisah —
  8. Guide `›` (membuka jendela Guide yang ada di samping flyout)
  9. About RedactSnap (menampilkan status lisensi: "Licensed ✓" / sisa trial)
  10. Quit `⌘Q`
- Navigasi `↑` `↓` `↩` di flyout saat key (menutup kekurangan sejak meninggalkan NSMenu).

## 2. Recall HUD (`⌥⌘X`)
- Hotkey Carbon kedua di `HotKeyManager`. Gagal registrasi → baris flyout menampilkan "⌥⌘X unavailable" (pola sama dengan ⌘⇧X).
- Membuka Quick-HUD dengan entri riwayat terbaru dalam **mode riwayat**:
  - Header: "N redacted" + "App · W×H · usia" + penanda "1 / 5" + `[×]`.
  - Tombol bulat `‹` `›` di sisi kiri/kanan pratinjau; `←` `→` juga berfungsi.
  - Tombol **Copy ↩** dan **Delete ⌫**; drag-out sama dengan HUD biasa.
  - **Tidak ada toggle kotak**: gambar asli tanpa sensor tidak pernah disimpan. Kotak deteksi disembunyikan.
  - Auto-dismiss 8 dtk, jeda saat hover/drag; `Esc` menutup.
- Riwayat kosong → HUD kecil "No recent snaps · ⌘⇧X to redact" yang hilang 2 dtk.
- `⌥⌘X` saat HUD riwayat sudah tampil = tutup (toggle).

## 3. Drag dari shelf + Genie
Pakai ulang `DragSourceNSView`, `DragFileStore`, `GenieAnimator`, `GenieGeometry`. Ubah `GenieGeometry` agar titik tujuan berupa parameter (`CGPoint` kursor atau frame status item), bukan hanya kursor.

| Fase | Perilaku |
|---|---|
| Mulai drag di kartu | Pasteboard drag = PNG + URL file sementara (sama dengan HUD). Kartu asal meredup 40%. |
| Kursor keluar dari shelf | Gambar kartu **Genie** dari frame kartu ke kursor (±0,35 dtk), drag image mengecil ≤ 150 pt. Shelf + flyout fade out 0,12 dtk agar tidak menutupi target drop. Auto-close shelf dikunci selama drag. |
| Drop berhasil (`operation != []`) | Shelf tetap tertutup. Tidak ada animasi tambahan. Clipboard tidak berubah. |
| Drop gagal atau `Esc` | **Genie terbalik**: gambar mengalir dari titik lepas kursor ke **ikon status item di menu bar** (±0,4 dtk), lalu shelf muncul lagi dengan kartu yang sama terpilih. Ikon status item berdenyut sekali (scale 1 → 1,15 → 1, 0,2 dtk) sebagai tanda "kembali". |
| Drag dari Quick-HUD / Recall HUD | Perilaku sekarang tetap (Genie ke kursor, gagal → HUD kembali). |
| Reduce Motion | Tanpa Genie dan denyut: drag image biasa, gagal → shelf fade in. |

Catatan: `draggingSession(_:endedAt:operation:)` memberi titik akhir di koordinat layar; konversi ke koordinat `TransientOverlayWindow` (pakai `CaptureGeometry` untuk layar dengan origin negatif). Frame status item: `statusItem.button?.window?.frame`. Bila ikon tersembunyi → tujuan pojok kanan atas layar utama.

## 4. Open at Login + toast launch pertama
- `SMAppService.mainApp.register()` / `.unregister()`; baca `.status` setiap flyout dibuka (user bisa mengubahnya di System Settings › General › Login Items). Error → switch kembali ke posisi semula, tanpa crash. Default **off** (opt-in).
- Toast launch pertama (sekali, flag di `AppState`): panel kecil di bawah status item, 6 dtk: "RedactSnap lives here. Press ⌘⇧X to redact an area." + tombol **Open at Login**. Bukan onboarding multi-halaman.

## 5. Data riwayat: nama app sumber
- Ambil `NSWorkspace.shared.frontmostApplication?.localizedName` **saat hotkey ditekan**, sebelum overlay tampil.
- Simpan di dalam **payload terenkripsi**, bukan di nama file (nama file tidak boleh membocorkan app yang di-screenshot). Format v2: `[1 byte versi=2][2 byte panjang nama][nama UTF-8][PNG]`, seluruhnya di dalam AES-GCM. Entri v1 tetap terbaca dan tampil "Unknown".
- Nama app tidak pernah di-log.

## 6. RAM (aturan §1.3 CLAUDE.md tetap)
- Thumbnail di-decode lazy via ImageIO (`kCGImageSourceThumbnailMaxPixelSize` = 452) hanya untuk kartu terlihat ± 2. `NSCache` dengan `countLimit = 6`. Semua dilepas saat shelf tutup.
- Target: RAM idle setelah ≥ 10 redaksi + buka/tutup shelf 10× **≤ 45 MB di build Release** (margin 5 MB). Jika lewat: pertimbangkan menghapus animasi terbang HUD sebelum memotong fitur shelf.

## 7. Dihapus dari panel lama
Daftar vertikal, header Undo/Redo/Hapus Semua/lencana jumlah, baris "Licensed ✓", baris menu di bawah daftar. "Hapus semua" pindah ke flyout sebagai item di bawah Auto-delete ("Clear History…", satu langkah undo). Kode `SnapHistory`, `SnapStore`, enkripsi, retensi **tidak berubah** selain format v2.

## 8. Definition of Done H4S3a
- [ ] Klik ikon → shelf muncul di bawah ikon, 2 kartu penuh + kartu ketiga di bawah fade; fade kanan hilang di ujung, fade kiri muncul setelah scroll.
- [ ] Scroll horizontal jalan dengan trackpad **dan** mouse roda biasa.
- [ ] Setiap kartu menampilkan label "N redacted · App · usia"; entri lama tampil "Unknown".
- [ ] `← → ↩ ⌫ ⌘Z Esc` berfungsi di shelf; `↑ ↓ ↩` di flyout.
- [ ] `menu ›`: hover membuka, keluar menutup setelah 0,25 dtk tanpa berkedip; klik mengunci.
- [ ] `⌥⌘X` membuka Recall HUD; `← →` berpindah entri; Copy/Delete/drag jalan; tidak ada kotak toggle.
- [ ] Drag kartu ke Slack/Chrome/Finder: Genie ke kursor, drop diterima. Drop di desktop kosong / `Esc`: Genie terbalik ke ikon menu bar, shelf muncul lagi. Reduce Motion: hanya fade.
- [ ] Open at Login: on → muncul di System Settings › Login Items; off → hilang; status sinkron setelah diubah dari System Settings.
- [ ] Toast launch pertama muncul sekali (`RS_DEFAULTS_SUITE` baru).
- [ ] Reduce Transparency: shelf, flyout, fade jadi solid; kontras teks ≥ 4,5:1 di Light dan Dark.
- [ ] Unit test: `GenieGeometry` dengan tujuan status item (termasuk layar origin negatif), format v2 encode/decode + baca v1, konversi delta scroll, logika hover/kunci flyout, index kartu setelah hapus/undo.
- [ ] RAM idle Release ≤ 45 MB (catat angka). Build 0 warning baru, semua test hijau.
- [ ] Debug `RS_PREVIEW`: tambah `shelf`, `shelf-empty`, `shelf-menu`, `recall` untuk cek visual.
- [ ] FEATURES.md §10–§11 diperbarui; commit `H4S3a: snap shelf, recall HUD, genie drag`.
