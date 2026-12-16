# RedactSnap — Spesifikasi v1.1: Editor (H5S1–H5S5, stretch H5S6)

> **Amandemen v1.2 (2026-12-16):** pintasan aktual ada di CLAUDE.md (blok "Pintasan editor aktual") dan menggantikan §3.1. Alat teks label (`T` lama) dan nomor langkah (`N`) dihapus dari scope. `T` kini = salin teks; Sensor Teks = `S`. Zoom editor, pena, marker, pena privasi, Sensor Teks, dan color picker sudah dibangun (lihat log H5S2–H5S6). Pin to screen belum disetujui.

> Disetujui alvin 2026-12-15 (cakupan). Dikerjakan **setelah** v1.0 rilis (H4S3b: notarisasi + DMG + tag `v1.0.0`).
> Basis kode: commit `d64f39f` (lihat `docs/FEATURES.md`). Nama tipe/file yang dirujuk di sini diambil dari FEATURES.md; jika di repo berbeda, ikuti repo dan catat di log.
> Urutan prioritas dokumen: CLAUDE.md → docs/BLUEPRINT.md → docs/SHELF-SPEC.md → **file ini** → `.claude/skills/`.
> Jika file ini bertentangan dengan skill atau kode yang sudah disetujui, **berhenti dan tanya alvin**.

## 0. Ringkasan

| Bagian | v1.0 | v1.1 |
|---|---|---|
| Koreksi gambar | Hanya klik kotak OCR di Quick-HUD | **Editor**: jendela kecil gaya Markup macOS |
| Sensor manual | Tidak ada (Pixelate/Solid Bar di luar scope) | Gambar kotak: **Blur**, **Pixelate**, **Solid Bar** |
| Crop | Tidak ada | Crop rasio bebas |
| Salin teks | Tidak ada | Salin semua teks / hanya seleksi; **teks di area tersensor tidak pernah ikut** |
| Anotasi | Tidak ada | Panah, kotak, highlight, teks, nomor langkah |
| Undo | Hanya hapus riwayat | Undo/redo semua edit di editor (`⌘Z` / `⇧⌘Z`) |
| Stretch (opsional, H5S6) | – | Pin to screen, color picker |
| Backlog | – | **v1.2 Snap Scroll** (hanya dicatat, tidak dispesifikasikan) |

Pintu masuk: ikon **Edit** (`pencil`) di samping Copy pada kartu Snap Shelf, di header Quick-HUD, dan di samping Copy pada Recall HUD.

---

## 1. Aturan keamanan editor (non-negotiable)

1. **Riwayat hanya berisi gambar yang sudah disensor.** Tidak ada perubahan pada aturan ini.
2. **Dua mode sumber:**
   | Mode | Dibuka dari | Gambar dasar | Kotak OCR otomatis | Bisa membuka sensor? |
   |---|---|---|---|---|
   | `live` | Quick-HUD (tepat setelah capture) | **Gambar asli** + `DetectedRegion` milik `HUDModel` | Tampil, bisa di-toggle seperti di HUD | Ya, hanya kotak OCR otomatis (sama dengan HUD) |
   | `committed` | Snap Shelf, Recall HUD | PNG hasil sensor dari riwayat | Tidak ada (sudah dipanggang ke piksel) | **Tidak.** Hanya bisa menambah sensor |
3. **Serah terima `live`:** saat Edit ditekan di Quick-HUD, kepemilikan gambar asli + region pindah dari `HUDModel` ke dokumen editor, lalu HUD ditutup **tanpa** melepas gambar ke tempat lain. Tidak boleh ada dua pemilik. Gambar asli dilepas saat editor ditutup (Done, Cancel, atau tutup jendela).
4. **Selesai (`Done`) menimpa entri riwayat yang sama dan clipboard sekaligus** (isi riwayat = isi clipboard, seperti toggle HUD). Selama mengedit, clipboard tetap berisi versi tersimpan terakhir (sudah tersensor), bukan pratinjau.
5. **Tidak pernah menyalin gambar tanpa sensor.** Gambar asli tidak pernah ditulis ke clipboard, disk, file drag, atau log. Satu-satunya jalan keluar gambar adalah render final (`EditorRenderer`) yang selalu menerapkan semua sensor aktif.
6. **Teks dari area tersensor tidak pernah tersalin** (§4.3), di mode mana pun.
7. Nol dependensi pihak ketiga, tanpa jaringan, tanpa Settings window, **tanpa entitlements baru**, tanpa perubahan `Info.plist` selain `MARKETING_VERSION`.
8. Log hanya jumlah/kategori/mode (`os.Logger`, subsystem `com.redactsnap.app`, kategori `editor`): misalnya `editor open mode=live size=2880x1800`, `editor done redactions=3 annotations=2 crop=1`. **Tidak pernah** isi teks, nama app sumber, atau data gambar.

---

## 2. Jendela editor

### 2.1 Tata letak
```
┌─────────────────────────────────────────────────────────────────────┐
│ ● ● ●  [▢ Select V] [⌗ Crop C] │ [▓ Redact B ▾] │ [↗ A][▭ R][▬ H][T][① N] │ ● │ [Aa Text S] [↶][↷]  Cancel  [Done] │ ← toolbar 44 pt
├─────────────────────────────────────────────────────────────────────┤
│                                                                     │
│                  [kanvas: gambar aspect-fit, latar kaca]            │
│                  ▓▓▓▓ (sensor)  ↗ (anotasi)  ┊crop┊                 │
│                                                                     │
├─────────────────────────────────────────────────────────────────────┤
│ 3 auto · 2 added · 1 note           Blur · 1240 × 860 px            │ ← status bar 24 pt, SF 11 sekunder
└─────────────────────────────────────────────────────────────────────┘
```

| Aspek | Spesifikasi |
|---|---|
| Jenis jendela | `NSWindow` (subclass `EditorWindow`), `styleMask [.titled, .closable, .resizable, .fullSizeContentView]`, `titlebarAppearsTransparent`, `titleVisibility = .hidden`, `isReleasedWhenClosed = false` (dikelola controller), `collectionBehavior [.moveToActiveSpace, .fullScreenAuxiliary]`, level `.normal`. |
| Ukuran awal | Gambar aspect-fit di dalam 70% `visibleFrame` layar yang memuat kursor, tidak lebih besar dari skala 1:1 (pt). Min 560×380 pt, maks 1200×800 pt (konten). Tengah di layar itu. |
| Toolbar | SwiftUI, gaya Markup: ikon SF Symbol 28×28 pt, grup dipisah garis tipis, tooltip berisi nama + shortcut. Alat aktif = kapsul aksen `Brand` (biru). `Done` = tombol primer biru (`CapsuleButtonStyle`), `Cancel` = sekunder. |
| Kanvas | Latar `GlassBackdrop`/`VisualEffectView` (Reduce Transparency → `#FBFBFD`/gelap solid). Gambar dengan sudut 8 pt dan bayangan lembut. Kursor berganti sesuai alat (crosshair untuk gambar kotak, I-beam untuk Text select). |
| Status bar | Kiri: "N auto · M added · K notes" (mode `committed`: "Already redacted · M added"). Kanan: gaya sensor aktif + ukuran hasil (setelah crop) dalam px. |
| Tutup | Tombol merah jendela, `Cancel`, `Esc` (lihat §2.4), atau `⌘W`. |

### 2.2 Fokus & aktivasi
- Membuka editor: catat `NSWorkspace.shared.frontmostApplication` (sebelum aktivasi), lalu `NSApp.activate(ignoringOtherApps: true)` + `makeKeyAndOrderFront`. Activation policy **tetap `.accessory`**: tanpa ikon Dock, tanpa menu bar app.
- Menutup editor: `orderOut`, lepas semua isi (§6), lalu aktifkan kembali app yang dicatat (`previousApp.activate()`), kecuali user sudah pindah ke app lain sendiri (frontmost sekarang bukan RedactSnap).
- Quick-HUD, Recall HUD, shelf tetap non-aktivasi seperti v1.0; editor satu-satunya jendela yang mengaktifkan app (selain modal izin/lisensi yang sudah ada).
- **Key equivalent tanpa menu bar:** app `.accessory` tidak punya menu Edit, sehingga `⌘Z/⌘C/⌘V/⌘A` di text field tidak terkirim. Pasang `NSApp.mainMenu` minimal berisi menu Edit (Undo, Redo, Cut, Copy, Paste, Select All) **hanya selama editor terbuka**, dan kembalikan ke keadaan semula saat tutup. Jika `LicenseWindow` sudah punya solusi untuk `⌘V`, pakai pola yang sama dan jangan menduplikasi.
- Hanya **satu** editor sekaligus. Edit pada snap lain saat editor terbuka: bila editor tidak punya perubahan → ganti isinya; bila ada perubahan → bawa editor ke depan dan header berkedip (tanpa dialog).

### 2.3 Pintu masuk

| Tempat | Kontrol | Keyboard |
|---|---|---|
| Kartu Snap Shelf | Tombol `pencil` 26×26 pt di samping Copy (muncul saat hover, sama dengan Copy/Delete) | `E` pada kartu terpilih |
| Quick-HUD | Tombol `pencil` di header, kiri dari `[×]` | – (HUD non-aktivasi, tidak menerima key) |
| Recall HUD | Tombol **Edit E** di samping **Copy ↩** | `E` |

- Membuka editor menutup shelf/HUD asal (tanpa animasi Genie; fade 0,12 dtk; Reduce Motion: langsung).
- Quick-HUD: tombol Edit **nonaktif** selama render toggle berjalan (aturan drag-out yang sama), aktif lagi setelah render selesai.
- Quick-HUD dalam keadaan OCR gagal ("Couldn't read text, nothing blurred", tidak ada yang disalin): Edit **tetap tersedia** sebagai jalan sensor manual. Di editor tampil banner kuning: "Text couldn't be read. Add blur manually." Tombol `Done` nonaktif sampai ada ≥ 1 sensor manual. Copy Text nonaktif.
- Riwayat mode *Don't keep*: shelf/Recall tidak punya entri, jadi hanya Quick-HUD yang bisa membuka editor; `Done` menulis clipboard saja.
- Editor **tidak** mengurangi trial dan tidak dikunci lisensi (bukan redaksi baru).

### 2.4 Selesai, batal, simpan
| Aksi | Perilaku |
|---|---|
| `Done` / `↩` (saat tidak sedang mengetik teks anotasi atau crop aktif) / `⌘↩` | Render final resolusi penuh di background → tulis clipboard (PNG + TIFF, `PasteboardWriter`, DPI dipertahankan) → `SnapHistory.replace(id:…)` menimpa entri yang sama → tutup editor. Header kartu/HUD berikutnya menampilkan jumlah sensor baru. |
| `Cancel` / `⌘W` / tombol tutup / `Esc` | Tanpa perubahan → langsung tutup. Ada perubahan → toolbar berganti strip konfirmasi: "Discard edits?" **[Keep Editing]** **[Discard]**; `Esc` kedua = Discard, `↩` = Keep Editing. Tanpa `NSAlert`. |
| `⌘C` | Ada seleksi teks (§4) → salin teks itu. Tidak ada → salin gambar hasil saat ini (render final, sama dengan Done tapi editor tetap terbuka dan **riwayat ikut diperbarui** agar riwayat = clipboard). |
| Entri riwayat hilang saat editor terbuka (kedaluwarsa/dihapus) | `Done` menambah entri baru (bila retensi mengizinkan) + clipboard. Tidak ada error. |
| Retensi | Entri yang ditimpa **mempertahankan epoch asal** (auto-delete tetap dihitung dari waktu capture). Jumlah di nama file = sensor aktif setelah edit (auto aktif + manual). |

---

## 3. Alat

### 3.1 Daftar alat & shortcut
| Alat | Key | Perilaku inti |
|---|---|---|
| Select | `V` | Default. Klik item buatan sesi ini → terpilih (handle 8 titik, sudut untuk resize). Drag = pindah. `⌫` = hapus. Mode `live`: klik kotak OCR = toggle blur (aturan HUD). |
| Crop | `C` | §3.2 |
| Redact | `B` | Drag kotak → sensor. `⇧B` atau menu `▾` berganti gaya: Blur → Pixelate → Solid Bar. Gaya terakhir diingat di UserDefaults (`editorRedactStyle`). |
| Arrow | `A` | Drag dari pangkal ke ujung; `⇧` mengunci 45°. |
| Rectangle | `R` | Kotak garis (tanpa isi). `⇧` = persegi. |
| Highlight | `H` | Kotak warna semi-transparan (multiply, alpha 0,35), tanpa garis. |
| Text | `T` | Klik → kotak teks satu baris yang bisa diketik (`NSTextField` sementara). `↩`/`Esc`/klik di luar = selesai. Kosong = dibatalkan. |
| Step | `N` | Klik → lingkaran bernomor berikutnya (1, 2, 3…). Hapus nomor tidak menomori ulang yang lain (lebih sederhana dan bisa diprediksi). |
| Select Text | `S` | §4 |
| Warna | `1`–`5` | Mengganti warna alat aktif **dan** item terpilih. |
| Undo / Redo | `⌘Z` / `⇧⌘Z` | §5 |
| Salin teks semua | `⇧⌘C` | §4 |

Shortcut satu huruf hanya aktif saat tidak sedang mengetik di text field.

### 3.2 Crop
- Masuk alat Crop: seluruh gambar dikelilingi bingkai crop dengan 8 handle; area di luar bingkai diredupkan 50%. Drag handle = ubah ukuran (rasio bebas, `⇧` = kunci rasio saat ini); drag di dalam = geser; drag di luar bingkai = buat bingkai baru.
- Label ukuran `W × H px` (kapsul gaya overlay seleksi v1.0) di pojok kanan bawah bingkai.
- Min 16×16 px. Bingkai selalu dijepit ke batas gambar.
- `↩` atau ganti alat = terapkan crop (satu langkah undo). `Esc` = batal ke crop sebelumnya.
- **Crop non-destruktif selama sesi:** `cropRect` disimpan di koordinat gambar sumber; crop ulang bisa memperluas lagi sampai batas sumber. Setelah `Done`, hasil di riwayat sudah ter-crop (membuka ulang dari shelf tidak bisa memperluas).
- Sensor/anotasi di luar crop tetap ada di model (jika crop diperluas lagi, muncul kembali) tetapi tidak ikut dirender.

### 3.3 Sensor manual (Redact)
| Gaya | Render (piksel sumber) | Catatan |
|---|---|---|
| Blur | `CIGaussianBlur`, radius `max(14, 0,4 × tinggi kotak)` px, urutan clamp → blur → crop → composite (sama dengan `BlurRenderer`, padding 0 karena user menggambar kotaknya sendiri) | Pakai ulang `BlurRenderer`; jangan membuat jalur blur kedua. |
| Pixelate | `CIPixellate`, ukuran blok `clamp(min(w, h) / 3, 16, 64)` px, center di origin kotak, lalu crop ke kotak | Blok kecil bisa ditebak ulang (serangan de-pixelate); batas bawah 16 px wajib. |
| Solid Bar | Isi warna solid `#262629` (Brand teks), 100% opaque, tanpa sudut bulat | Paling aman; tooltip: "Safest: fully covers". |

- Kotak minimum 6×6 px (lebih kecil = diabaikan). Koordinat dijepit ke gambar.
- Kotak sensor tampil di kanvas dengan outline merah 1,5 pt (aturan v1.0: merah hanya untuk sensor); terpilih = handle.
- Gaya kotak terpilih bisa diganti lewat `⇧B`/menu (satu langkah undo).
- Sensor manual dirender **sebelum** anotasi, sehingga anotasi bisa di atasnya tetapi sensor tidak pernah tertimpa oleh piksel asli.
- Mode `committed`: sensor yang sudah ada di piksel tidak punya kotak dan tidak bisa dipilih/dihapus.

### 3.4 Anotasi
| Jenis | Gambar | Ukuran default (pada skala gambar) |
|---|---|---|
| Arrow | Garis + kepala panah terisi, ujung bulat | Tebal `max(3, sisi pendek gambar / 220)` px |
| Rectangle | Garis, sudut 4 px | Tebal sama dengan panah |
| Highlight | Isi warna, alpha 0,35, blend multiply | – |
| Text | SF Pro Semibold, latar kapsul putih 85% di belakang teks agar terbaca | Tinggi huruf `max(14, sisi pendek / 40)` px; maks 200 karakter, satu baris |
| Step | Lingkaran isi warna + angka putih SF Rounded Bold | Diameter `max(22, sisi pendek / 30)` px |

- **Palet anotasi** (konten gambar, bukan chrome UI; tambahkan ke `Brand` sebagai `Brand.annotation`): `1` merah `#E5484D` (default), `2` biru `#3C85E2`, `3` kuning `#F5C518` (default Highlight), `4` hijau `#74CB79`, `5` gelap `#262629`. Tanpa ungu/pink.
- Ukuran dihitung dari ukuran gambar, bukan dari zoom kanvas, agar hasil konsisten.
- Anotasi tidak memengaruhi Copy Text (§4 memakai render tanpa anotasi).

---

## 4. Salin teks (Live Text via Vision)

### 4.1 Kenapa bukan `ImageAnalysisOverlayView` (VisionKit)
Overlay VisionKit menyalin apa pun yang terbaca dan tidak bisa mengecualikan area tersensor. Karena itu editor memakai `TextRecognizer` yang sudah ada (Vision, en-US, timeout 3 dtk) dan seleksi buatan sendiri.

### 4.2 Perilaku
- OCR **lazy**: berjalan pertama kali saat user memilih alat Select Text (`S`) atau menekan `⇧⌘C`. Pratinjau menampilkan spinner kecil di status bar. Hasil di-cache selama editor terbuka dan **dibuang** setiap kali sensor/crop berubah (OCR ulang saat dibutuhkan lagi).
- Alat Select Text: token kata yang bisa disalin diberi garis bawah tipis saat hover; drag = seleksi rentang kata dalam urutan baca (baris atas→bawah, kiri→kanan), highlight biru aksen 25%. `⌘A` = pilih semua. `⌘C` = salin seleksi. Klik di luar teks = batal seleksi.
- Tombol toolbar **Text** (`Aa`) = menu kecil: "Copy All Text ⇧⌘C" / "Select Text S".
- Setelah menyalin: status bar "Copied N words ✓" 1,4 dtk. Bila 0 kata bisa disalin: "No copyable text".
- **Clipboard teks:** menyalin teks mengganti isi clipboard dengan string (`.string`). Ini disengaja oleh user dan **tidak** mengubah riwayat. Aturan "riwayat = clipboard" berlaku untuk gambar.

### 4.3 Aturan "teks tersensor tidak ikut" (wajib, diuji)
1. OCR dijalankan pada **render tersensor tanpa anotasi** (`EditorRenderer.render(state, annotations: false)`), dengan crop diterapkan. Tidak pernah pada gambar asli, juga di mode `live`.
2. Hasil Vision dipecah ke token kata dengan `VNRecognizedText.boundingBox(for:)` per rentang kata.
3. Token **dibuang** bila kotaknya beririsan (setelah diperluas 2 px) dengan kotak sensor aktif mana pun: kotak OCR otomatis yang ter-blur (mode `live`) dan sensor manual. Di mode `committed` letak blur lama tidak diketahui (sudah dipanggang ke piksel), jadi perlindungannya adalah poin 1 dan 4.
4. Token yang **cocok `SensitivePatterns`** dan berada di mode `committed` dibuang juga (sisa yang lolos dari blur lama dianggap tidak sengaja). Di mode `live`, token yang user buka sensornya dengan sengaja (toggle off) boleh disalin.
5. Token yang dibuang tidak diganti apa pun; spasi ganda dirapikan; struktur baris dipertahankan (`\n` per baris).
6. Teks hasil OCR hanya ada di memori selama editor terbuka; tidak pernah di log, disk, atau riwayat.

Logika 2–5 adalah fungsi murni `TextExtraction.copyableText(tokens:redactions:mode:)` dengan unit test.

---

## 5. Model & undo

### 5.1 Struktur
```swift
// Core/Editor — semua tipe nilai, murni, Equatable, tanpa AppKit
enum EditorSourceMode { case live, committed }

struct EditorState: Equatable {
    var imageSize: CGSize                 // px sumber
    var cropRect: CGRect                  // px sumber; default = bounds penuh
    var autoRegions: [AutoRegionState]    // live saja: id + rect + category + isRedacted
    var redactions: [ManualRedaction]     // id, rect (px sumber), style
    var annotations: [Annotation]         // id, kind, color, z-order = urutan array
    var nextStep: Int
}
enum RedactionStyle: String { case blur, pixelate, solidBar }
enum AnnotationKind: Equatable {
    case arrow(from: CGPoint, to: CGPoint)
    case rectangle(CGRect)
    case highlight(CGRect)
    case text(String, origin: CGPoint)    // String hanya di memori, tidak pernah di-log
    case step(Int, center: CGPoint)
}
```
- Gambar (`CGImage`) **tidak** ada di `EditorState`. Gambar dipegang `EditorDocument` (kelas `@MainActor`): `source: CGImage`, `mode`, `historyEntryID: UUID?`, `previewBase: CGImage` (versi kecil), plus `EditHistory<EditorState>`.
- Semua koordinat dalam **px gambar sumber** (sebelum crop). Konversi kanvas ↔ gambar hanya di `EditorGeometry` (murni, teruji).

### 5.2 Undo/redo
- `EditHistory<State>`: tumpukan snapshot `EditorState` (murah, tanpa bitmap). Maks **100** langkah; yang paling lama dibuang.
- Satu langkah per aksi selesai: drag sensor/anotasi selesai (mouseUp), crop diterapkan, toggle kotak OCR, ganti warna/gaya, hapus, teks selesai diketik. Drag yang sedang berjalan **tidak** menambah langkah (coalesce).
- `⌘Z` saat sedang drag = batalkan drag itu saja.
- Toolbar ↶ ↷ nonaktif bila tumpukan kosong. `Done` tidak menyimpan riwayat undo (sesi berikutnya mulai bersih).

### 5.3 Render
- `EditorRenderer` (murni di atas CoreImage/CoreGraphics, background, `autoreleasepool`): `source` → kotak OCR aktif (mode `live`, `BlurRenderer` yang ada) → sensor manual (urut array) → crop → anotasi (`AnnotationPainter`, CoreGraphics + CoreText) → `CGImage`.
- **Pratinjau:** `previewBase` = sumber diperkecil sekali (ImageIO/`CILanczosScaleTransform`) ke sisi panjang ≤ 2× ukuran kanvas dalam px (maks 2400 px). Sensor dirender ulang pada `previewBase` setelah setiap langkah (debounce 30 ms, hanya render terakhir yang dipakai, pola "supersede" dari HUD), dengan radius/blok diskalakan.
- Anotasi di kanvas digambar oleh `AnnotationPainter` yang **sama** di dalam `CALayer` (`draw(in:)`), sehingga pratinjau = hasil final. Jangan memakai `NSView.draw(_:)` layar penuh (pelajaran overlay seleksi ±151 MB).
- **Final** (Done/`⌘C` gambar): render resolusi penuh dari `source`, `CIContext` lazy `.cacheIntermediates: false`, `clearCaches()` setelah selesai.

---

## 6. RAM & batas ukuran

| Aturan | Nilai |
|---|---|
| Siklus hidup | `EditorController` membuat jendela + `EditorDocument` saat dibuka; saat tutup: `contentView = nil`, dokumen, `previewBase`, cache OCR, `EditHistory` dilepas, jendela dilepas, lalu `MemoryRelief` (pressure relief 1 dtk kemudian). Tidak ada singleton yang memegang gambar. |
| RAM idle (setelah editor ditutup) | **< 50 MB** (target ≤ 48 MB Release, sama dengan v1.0). Ukur 10 dtk setelah tutup, setelah 10× buka-edit-Done. |
| RAM puncak saat mengedit | ≤ 180 MB untuk tangkapan 5K penuh (5120×2880). Catat angka; lewat = optimasi sebelum lanjut. |
| Batas ukuran sumber | **≤ 24 MP dan sisi panjang ≤ 8192 px** (mencakup layar 6K penuh 6016×3384 = 20,4 MP). |
| Di atas batas | Tombol Edit nonaktif dengan tooltip "Too large to edit (max 24 MP)"; tombol `E` tidak melakukan apa pun selain status shelf "Too large to edit". Tidak ada downscale diam-diam (mengubah resolusi hasil). |
| Batas jumlah item | Maks 200 sensor manual + anotasi per sesi; lewat → alat menggambar nonaktif dengan status "Limit reached". |

---

## 7. Gerak & aksesibilitas
- Buka: jendela fade + skala 0,98 → 1 (`Motion`, 0,18 dtk). Tutup: fade 0,12 dtk. Reduce Motion: fade saja.
- Item baru: muncul tanpa animasi (respon instan). Hapus: fade 0,1 dtk. Konfirmasi "Copied ✓": sama dengan shelf.
- Reduce Transparency: toolbar, kanvas, strip konfirmasi solid; kontras teks ≥ 4,5:1 Light/Dark.
- VoiceOver: setiap tombol alat berlabel ("Redact, Blur style, B"); kanvas = `AXImage` dengan deskripsi "Screenshot, 3 areas redacted, 2 annotations"; item terpilih diumumkan ("Blur box selected").
- Keyboard penuh: semua alat, warna, undo/redo, Done/Cancel, salin bisa tanpa mouse kecuali menggambar kotak/panah. Panah keyboard (`← ↑ → ↓`) menggeser item terpilih 1 px, `⇧` 10 px (satu langkah undo per rangkaian tekan, coalesce 0,5 dtk).

---

## 8. Kasus tepi

| Kasus | Perilaku |
|---|---|
| `⌘⇧X` saat editor terbuka | Seleksi berjalan seperti biasa; editor tetap terbuka (dan dikecualikan dari capture karena satu app). HUD baru tidak menutup editor. |
| `⌥⌘X` / klik ikon saat editor terbuka | Recall HUD/shelf tampil normal; Edit di sana mengikuti aturan "satu editor" (§2.2). |
| HUD auto-dismiss saat serah terima | Serah terima terjadi sinkron di main actor sebelum HUD ditutup; timer auto-dismiss dibatalkan lebih dulu. |
| Toggle HUD masih render saat Edit ditekan | Edit nonaktif sampai render selesai (§2.3). |
| Layar berubah/monitor dicabut | Jendela dipindah ke layar utama oleh sistem; tidak ada penanganan khusus. Uji sekali. |
| Space berganti / app fullscreen | `.moveToActiveSpace` + `.fullScreenAuxiliary`: editor muncul di Space aktif. |
| App quit (`⌘Q` dari flyout) dengan editor berisi perubahan | Perubahan dibuang tanpa dialog (konsisten dengan app menu bar); tidak ada yang ditulis ke disk. |
| Retensi `On quit` / `Don't keep` | Tidak berubah; editor tidak menyimpan apa pun sendiri. |
| Entri v1 (tanpa nama app) | Bisa diedit; disimpan ulang sebagai format v2 dengan nama app "Unknown" (jangan dikarang). |
| Gambar sangat kecil (< 64 px) | Editor tetap terbuka; kanvas memperbesar ke min 560 pt dengan interpolasi `nearest` agar piksel jelas. |
| Crop membuang semua sensor | Diperbolehkan. Jumlah di nama file dihitung ulang (bisa 0, titik status jadi abu). |
| Semua kotak OCR di-toggle off di mode `live` lalu Done | Diperbolehkan (sama dengan HUD v1.0). |
| Kunci Keychain riwayat hilang | `Done` tetap menulis clipboard; riwayat tidak menyimpan (perilaku v1.0). |
| OCR Copy Text timeout | Status "Couldn't read text"; tidak ada yang disalin. |

---

## 9. Penempatan file

| File | Peran |
|---|---|
| `Core/Editor/EditorState.swift`, `ManualRedaction.swift`, `RedactionStyle.swift`, `Annotation.swift`, `AnnotationKind.swift`, `AutoRegionState.swift`, `EditorSourceMode.swift` | Model nilai murni |
| `Core/Editor/EditHistory.swift` | Undo/redo generik, murni |
| `Core/Editor/EditorGeometry.swift` | Kanvas ↔ gambar, clamp, hit test handle, kunci 45°/rasio |
| `Core/Editor/EditorLimits.swift` | Batas MP/px/item, ukuran default anotasi |
| `Core/Editor/EditorRenderer.swift` | Komposisi final & pratinjau (pakai ulang `BlurRenderer`) |
| `Core/Editor/AnnotationPainter.swift` | Gambar anotasi ke `CGContext` (dipakai kanvas dan final) |
| `Core/Editor/TextExtraction.swift` | Token kata, filter sensor, rakit teks |
| `UI/Editor/EditorController.swift` | Siklus hidup jendela, fokus/aktivasi, mainMenu Edit, serah terima, Done/Cancel, MemoryRelief |
| `UI/Editor/EditorWindow.swift` | Subclass `NSWindow`, routing key |
| `UI/Editor/EditorDocument.swift` | Pemilik gambar + state + history + cache OCR |
| `UI/Editor/EditorView.swift`, `EditorToolbar.swift`, `EditorStatusBar.swift`, `EditorConfirmStrip.swift` | SwiftUI |
| `UI/Editor/EditorCanvasView.swift` | `NSView` berbasis layer: mouse, kursor, handle, crop, seleksi teks |
| `UI/Editor/AnnotationLayer.swift`, `CropOverlayLayer.swift` | Layer kanvas |
| `Core/History/SnapHistory.swift` | **Tambah** `replace(id:png:redactionCount:)` (pertahankan epoch & nama app) |
| `UI/SnapClipboard/ShelfCardView.swift`, `ShelfController.swift` | Tombol Edit + `E` |
| `UI/HUD/HUDContentView.swift`, `HUDModel.swift`, `HUDPresenter.swift` | Tombol Edit + `handOffToEditor()` |
| `UI/Recall/RecallView.swift`, `RecallController.swift` | Tombol Edit + `E` |
| `UI/SnapClipboard/GuideView.swift` | Tambah baris shortcut editor |
| `UI/Shared/Brand.swift` | `Brand.annotation` (5 warna) |
| `App/DebugPreview…` (pola `RS_PREVIEW` yang ada) | `editor-live`, `editor-committed`, `editor-ocr-failed` |
| `Tests/EditorStateTests.swift`, `EditHistoryTests.swift`, `EditorGeometryTests.swift`, `EditorRendererTests.swift`, `TextExtractionTests.swift`, `EditorLimitsTests.swift` | Unit test |
| `docs/FEATURES.md` | Bagian baru "§19 Editor (v1.1)" |
| `project.yml` | `MARKETING_VERSION: "1.1.0"`, `CURRENT_PROJECT_VERSION` +1 (di H5S5) |

---

## 10. Sesi kerja & Definition of Done

> Satu sesi = satu milestone = satu commit. Di akhir setiap sesi: centang log progres CLAUDE.md (+ RAM), update FEATURES.md, lalu **berhenti dan minta persetujuan alvin** sebelum sesi berikutnya.
> DoD kumulatif di setiap sesi: build 0 error / 0 warning baru, semua test hijau, RAM idle < 50 MB setelah editor ditutup, tidak ada teks/gambar di log (`log stream --predicate 'subsystem == "com.redactsnap.app"'` dicek sekilas).

### H5S1 — Fondasi editor, pintu masuk, crop, undo
**Kerjakan:** §1, §2 (semua), §3.2 Crop, §5 (model, `EditHistory`, render pratinjau + final tanpa sensor manual/anotasi), §6, `SnapHistory.replace`, tombol Edit di shelf/Quick-HUD/Recall, serah terima `live`.
**DoD:**
- [ ] Ikon Edit muncul di samping Copy pada kartu shelf (hover) dan Recall HUD, serta di header Quick-HUD; `E` jalan di shelf dan Recall.
- [ ] Editor terbuka di Space aktif, tanpa ikon Dock; setelah Done/Cancel, app yang sebelumnya aktif kembali menjadi frontmost (cek di TextEdit: langsung bisa mengetik).
- [ ] Mode `live`: kotak OCR tampil dan bisa di-toggle; HUD tertutup saat Edit; tidak ada referensi gambar asli tersisa setelah editor tutup (cek: `HUDModel` tidak lagi memegang gambar; RAM kembali).
- [ ] Mode `committed`: tidak ada kotak OCR; status bar "Already redacted".
- [ ] Crop rasio bebas + label px + `↩`/`Esc`; crop bisa diperluas lagi dalam sesi.
- [ ] `⌘Z`/`⇧⌘Z` untuk crop dan toggle; tombol ↶ ↷ status benar.
- [ ] Done: clipboard + entri riwayat yang sama tertimpa (cek: kartu shelf berubah, `⌘V` di Preview = hasil, jumlah kartu tetap). Epoch asal dipertahankan.
- [ ] Cancel dengan perubahan → strip "Discard edits?"; tanpa perubahan → langsung tutup.
- [ ] `⌘C`/`⌘V`/`⌘A` jalan di text field mana pun di editor (mainMenu Edit sementara).
- [ ] Gambar > 24 MP: Edit nonaktif + tooltip (uji dengan fixture sintetis).
- [ ] Unit test: `EditHistory` (push/undo/redo/batas 100/redo terhapus setelah push baru), `EditorGeometry` (kanvas↔gambar dengan crop, clamp, origin), `EditorLimits`, `SnapHistory.replace` (id/epoch/nama app tetap).
- [ ] RAM: 10× buka-crop-Done → idle < 50 MB (catat); puncak 5K ≤ 180 MB (catat).
- [ ] Commit `H5S1: editor foundation, entry points, crop, undo`.

### H5S2 — Sensor manual (Blur / Pixelate / Solid Bar)
**Kerjakan:** §3.1 alat Select + Redact, §3.3, render sensor di pratinjau + final, select/move/resize/delete, ganti gaya.
**DoD:**
- [ ] Gambar kotak dengan `B`; `⇧B` berganti gaya; gaya terakhir diingat setelah restart.
- [ ] Ketiga gaya dirender sesuai §3.3 di pratinjau dan hasil final (cek `⌘V` di Preview, zoom 400%: Solid Bar 100% opaque, Pixelate blok ≥ 16 px).
- [ ] Mode `committed`: blur lama tidak bisa dipilih/dihapus; sensor baru bisa ditambah, dipindah, diubah ukurannya, dihapus `⌫`.
- [ ] Setiap aksi = satu langkah undo; drag tidak membanjiri undo.
- [ ] Unit test `EditorRendererTests`: piksel di dalam Solid Bar = `#262629`; piksel di dalam Blur/Pixelate ≠ piksel sumber; piksel di luar semua kotak = piksel sumber; ukuran output = `cropRect`; urutan sensor sebelum anotasi.
- [ ] Commit `H5S2: manual redaction blur/pixelate/solid bar`.

### H5S3 — Salin teks (semua / seleksi) tanpa teks tersensor
**Kerjakan:** §4 seluruhnya.
**DoD:**
- [ ] `⇧⌘C` menyalin semua teks yang bisa disalin; alat `S` + drag menyalin seleksi; `⌘A` lalu `⌘C` = semua.
- [ ] Teks di bawah sensor manual atau kotak OCR yang aktif **tidak** muncul di hasil (uji fixture: email + `sk-…` diblur, teks lain tersalin utuh).
- [ ] Mode `live`: kotak yang di-toggle off → teksnya boleh tersalin. Mode `committed`: token yang cocok `SensitivePatterns` tidak tersalin.
- [ ] Menambah sensor setelah OCR → cache dibuang; salin berikutnya tidak memuat teks yang baru disensor.
- [ ] OCR berjalan pada render tersensor (bukan sumber asli) — dibuktikan oleh test atau assert Debug.
- [ ] Tidak ada teks OCR di log; cache teks dilepas saat tutup.
- [ ] Unit test `TextExtractionTests`: irisan tepat di batas (padding 2 px), token sebagian beririsan dibuang, urutan baris/kata, spasi dirapikan, mode live vs committed.
- [ ] Commit `H5S3: copy text with redaction filter`.

### H5S4 — Anotasi ringan
**Kerjakan:** §3.4, palet `Brand.annotation`, warna `1`–`5`, `AnnotationPainter` di kanvas dan final.
**DoD:**
- [ ] Panah (`⇧` 45°), kotak (`⇧` persegi), highlight, teks (ketik, `↩` selesai, kosong dibatalkan), nomor langkah berurutan.
- [ ] Item bisa dipilih, dipindah (mouse dan panah keyboard), dihapus, diganti warnanya; semuanya bisa di-undo.
- [ ] Pratinjau identik dengan hasil final (bandingkan tangkapan kanvas vs `⌘V` di Preview pada 3 ukuran gambar).
- [ ] Ukuran anotasi konsisten terhadap ukuran gambar, bukan zoom jendela.
- [ ] Anotasi tidak memengaruhi Copy Text.
- [ ] Unit test: ukuran default dari `EditorLimits`, kunci 45°, nomor langkah berikutnya setelah hapus/undo, hit test item terpilih (z-order).
- [ ] Commit `H5S4: annotations`.

### H5S5 — Kasus tepi, aksesibilitas, RAM, rilis 1.1.0
**Kerjakan:** §7, §8, Guide, `RS_PREVIEW` editor, audit RAM/leak, `MARKETING_VERSION 1.1.0`, notarisasi + DMG dengan pipeline H4S3b.
**DoD:**
- [ ] Semua baris tabel §8 diuji (catat hasil per baris di FEATURES.md §19).
- [ ] Reduce Motion, Reduce Transparency, VoiceOver (label alat, deskripsi kanvas) diperiksa Light & Dark.
- [ ] Guide memuat shortcut editor (`E`, `V C B A R H T N S`, `1–5`, `⌘Z`, `⇧⌘Z`, `⇧⌘C`, `↩`, `Esc`).
- [ ] Instruments Leaks 5 menit dengan 20× buka-edit-Done: 0 leak di jalur editor; RAM idle Release < 50 MB (target ≤ 48 MB), catat angka.
- [ ] `nettop`: tidak ada lalu lintas selama sesi editor. Entitlements tetap kosong (`codesign -d --entitlements - …`).
- [ ] DMG `RedactSnap-1.1.0.dmg` notarized + stapled (`spctl` accepted).
- [ ] FEATURES.md §19 lengkap; BACKLOG berisi "v1.2 Snap Scroll" dan item stretch yang belum dikerjakan.
- [ ] Commit `H5S5: editor polish, a11y, v1.1.0` + tag `v1.1.0`.

### H5S6 — STRETCH (hanya jika alvin menyetujui secara eksplisit setelah H5S5)
**Pin to screen**
- Toolbar editor: tombol `pin` (`P`). Membuat `NSPanel` non-aktivasi borderless level `.floating`, `.canJoinAllSpaces`, berisi render final (sudah tersensor); editor ditutup seperti Done (riwayat + clipboard diperbarui).
- Panel pin: drag untuk memindah, scroll = opasitas 30–100%, klik dua kali atau `Esc` saat hover = tutup, maks **3** pin (pin ke-4 menutup yang paling lama). Tidak bertahan setelah quit.
- RAM: gambar pin dipegang selama pin hidup; anggaran idle diukur **tanpa** pin. Satu pin 5K ≤ +60 MB.

**Color picker**
- Alat `I` (pipet) di editor: hover menampilkan lup 9×9 piksel + hex; klik menyalin `#RRGGBB` sebagai teks ke clipboard (status "Copied #3C85E2 ✓"). Sampel diambil dari **render tersensor** (bukan sumber asli; area tersensor memberi warna hasil sensor). Bukan `NSColorSampler` (itu mengambil layar, bukan gambar).

**DoD stretch:** fitur di atas + unit test sampling piksel + RAM tercatat; commit `H5S6: pin to screen, color picker`.

---

## 11. Di luar scope v1.1
Snap Scroll (v1.2, backlog) · simpan ke file/Export · panah melengkung · font/ukuran kustom · teks label · nomor langkah · pin to screen (belum disetujui) · rotasi/flip · filter gambar · blur wajah otomatis · berbagi/upload · Settings window · shortcut kustom · bahasa OCR selain en-US.
