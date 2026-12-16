# Audit H6S0 (baca-saja)

Tanggal 2026-12-16 · kode `1688413` · tag yang ada: `v1.0.0`. Tidak ada kode, `project.yml`, atau `CLAUDE.md` yang diubah. Satu perubahan lama di `SelectionOverlayController.swift` (2 baris komentar terhapus) dipulihkan atas izin alvin.

## 1. Ringkasan
| | Jumlah | Inti |
|---|---|---|
| P0 | 1 | Perubahan sensor dalam 0,5 dtk setelah geser keyboard bisa hilang dari hasil, pratinjau tidak ikut berubah |
| P1 | 4 | RAM idle 64–73 MB setelah halaman padat teks; puncak editor 221 MB; latensi halaman padat 1,85 dtk; `get-task-allow` di Release |
| P2 | 11 | 3 file > 600 baris, test yang kurang, riwayat, utang spec |
| P3 | 6 | Kosmetik dan dokumen |

Test: 214, 0 gagal, 10,3 dtk. Warning kode kita: 2 (sama di Debug dan Release). Jaringan di luar `Licensing/`: 0. Teks OCR di log: 0. Dependensi: 0.

## 2. Temuan

### P0
**P0-1 · Perubahan editor hilang setelah geser keyboard.** `UI/Editor/EditorDocument.swift:338-359` (`nudgeSelection`), `:388-395` (`endDrag`).
- Penyebab: `nudgeSelection` membuka `dragBase` dan baru menutupnya 0,5 dtk kemudian. Bila ada `commit` di antaranya (tambah/hapus kotak, ganti gaya, toggle kotak OCR, undo), `endDrag` mengembalikan `state` ke keadaan sebelum geser. `commit` berikutnya dianggap tidak berubah, jadi `state` tetap yang lama dan pratinjau tidak dirender ulang.
- Dampak: `renderFinal` memakai `state`. Pratinjau bisa menunjukkan sensor yang tidak ada di hasil Done/⌘C. Jendela waktunya sempit (< 0,5 dtk), tetapi akibatnya data tanpa sensor.
- Bukti: 3 test sementara di salinan repo, 3 gagal: kotak baru hilang (1, seharusnya 2); kotak terhapus muncul lagi (1, seharusnya 0); posisi kembali ke 50 (seharusnya 60) setelah ganti gaya. Akibat pada pratinjau dibaca dari kode, belum dilihat di layar.
- Usulan: tuntaskan geser yang tertunda sebelum setiap `commit`, undo/redo, dan render final; batalkan `nudgeTask` di `release()`. Jadikan 3 test itu permanen. Fase 1, commit kode pertama. Risiko rendah.

### P1
**P1-1 · RAM idle melewati 50 MB setelah halaman padat teks.** 12 redaksi layar penuh dengan 144 temuan: 69 MB pada 12 dtk dan tetap 69 MB pada 60 dtk; 73 MB setelah buka editor + zoom. `vmmap`: `MALLOC_SMALL` kotor 45 MB (halaman ringan: 32 MB). `leaks`: 0, jadi ini memori yang ditahan atau terfragmentasi, belum diketahui pemiliknya. Beban ringan (5 baris teks) tetap 45 MB. Fase 2.

**P1-2 · Puncak editor 221 MB (batas 180 MB)** pada 2878×1798 px, saat Sensor Teks/Salin Teks menjalankan OCR resolusi penuh (`EditorDocument.swift:400-428`). H5S1 mencatat 151 MB sebelum alat teks ada. Fase 2.

**P1-3 · Latensi halaman padat: median 1848 ms** (target BLUEPRINT < 1,0 dtk). Halaman ringan 538 ms, di atas target Fase 2 (< 500 ms) dan rentang H3S1 (219–478 ms); metode uji berbeda, jadi belum tentu regresi. Pembagian waktu OCR/blur/encode belum diukur. Fase 2.

**P1-4 · Entitlement `com.apple.security.get-task-allow = true`** di `build/RedactSnap-1.0.0.dmg` dan build Release lokal. Aturan: entitlements kosong. Dampak: proses lain milik user yang sama dapat men-debug app dan membaca memorinya, termasuk gambar asli. Notarisasi kelak juga akan menolaknya. Penyebab yang paling mungkin: Xcode menyuntikkan entitlement dasar; `CODE_SIGN_INJECT_BASE_ENTITLEMENTS` tidak diatur di `project.yml`. Usulan: `NO` untuk Release, lalu verifikasi `codesign`. Fase 1 atau 5 (keputusan K3).

### P2
| ID | Lokasi | Temuan | Fase |
|---|---|---|---|
| P2-1 | `EditorCanvasView.swift` (679), `ShelfController.swift` (679), `EditorDocument.swift` (634) | Melebihi 400 baris; tipe utamanya > 300 baris | 1 |
| P2-2 | `PixelSampler.swift:32`, `:65`; `EditorCanvasView.swift:421` | Tiga force-unwrap. Tidak ada di jalur capture → pasteboard; ada di color picker dan hit test editor. `try!`, `as!`, IUO: 0 | 1 |
| P2-3 | `GenieAnimator.swift:80-98` | Pengukur jeda (timer 4 ms selama 0,5 dtk) ikut berjalan di Release, dan sumber 2 warning concurrency | 1/2 |
| P2-4 | `SnapHistory.swift:67` | Timer 30 dtk berulang selama app hidup. CPU tetap 0,0%, tetapi target Fase 2 = tanpa timer berulang saat idle. Usulan: satu timer ke kedaluwarsa berikutnya | 2 |
| P2-5 | `SnapHistory.swift` `update`/`replace` | Gagal menyimpan (mis. kunci Keychain hilang) tidak dilaporkan: clipboard baru, riwayat tetap yang lama | 3 |
| P2-6 | `ShelfController.swift` `lastClosed` | Potret PNG shelf (sudah tersensor) tetap di RAM setelah snap dihapus/kedaluwarsa, sampai shelf dibuka-tutup lagi | 2 |
| P2-7 | `TextExtraction.swift:24-32` | Filter mode `committed` memeriksa per kata, jadi pola berspasi (kartu `4111 1111 …`, telepon) tidak tertangkap bila lolos dari blur lama. Dibaca dari kode, belum diuji | 3 |
| P2-8 | `HUDModel.canEdit`, `AppDelegate.showStatus` | EDITOR-SPEC §2.3: Edit tersedia saat OCR gagal. Belum dibangun (K1) | 3 |
| P2-9 | `GuideView.swift:15-25` | Tidak ada satu pun pintasan editor | 3 |
| P2-10 | `ShelfCardView.swift:64` | VoiceOver: tombol Edit/Copy/Delete pada kartu tersembunyi (`children: .ignore`). Deskripsi kanvas (`EditorView.swift:55`) tidak menyebut anotasi | 3 |
| P2-11 | 10 file | Lebih dari satu tipe tingkat atas: `LoginItem`, `SnapEntry`, `SnapKeyProvider`, `SnapStore`, `PixelSampler`, `ShelfView`, `ShelfModel`, `FlyoutView`, `GuideView`, `EditorCanvasView` | 1 |
| P2-12 | `EditorDocument+Items.swift` (`sizeValue`, setter) | Ditemukan di H6S1: mengubah ukuran marker yang dipilih lewat alat Select memakai ukuran dasar pena, sehingga marker langsung menyusut. Dibaca dari kode, belum diuji; tidak diubah karena Fase 1 tanpa perubahan perilaku | 3 |

### P3
| ID | Temuan | Fase |
|---|---|---|
| P3-1 | Kode mati: `EditorState.nextStep`, komentar "teks, nomor langkah" di `AnnotationMetrics.swift:3`, `SnapHistory.newestID`, `ShelfModel.cardSnapshotProvider`, `EditorController.isOpen`. Hanya dipakai test: `GenieGeometry.dropRect`, `TextExtraction.copyableText` | 1 |
| P3-2 | Dua `NSLog` di `ShelfController.swift:199`, `:202` (tanpa konten; seharusnya `Logger`) | 1 |
| P3-3 | Warna literal di luar `Brand.swift`: `EditorCanvasView.swift:80-86`, `:171`, `:248`; merah/oranye langsung di `RegionOverlayView`, `HUDBackground`, `ShelfCardView`, `FlyoutView`, `EditorConfirmStrip`, `RedactionDemo`, `LicenseView` | 3 |
| P3-4 | Petunjuk "Click a box to toggle blur" tampil di mode `committed`, padahal tidak ada kotak | 3 |
| P3-5 | OCR ditulis dua kali di `TextRecognizer.swift` (`recognize` dan `recognizeWords`: konfigurasi + timeout sama) | 1 |
| P3-6 | Perintah Release di CLAUDE.md (H1S1) tanpa `-destination` menghasilkan **arm64 saja** di mesin ini. Dengan `-destination 'generic/platform=macOS'`: `x86_64 arm64`. Build rilis 1.0.0 (`build-dist`) sudah universal | 1 (dokumen) |

### Diperiksa dan bersih
- **Jalur keluar gambar:** HUD dan toggle (`RedactionPipeline.compose`; render gagal = error), drag HUD (`dragContent` nil selama render), shelf/Recall (dari riwayat), editor (`EditorRenderer`). Semua hanya mengeluarkan hasil render. Tidak ada jalur lain ditemukan. Pengecualian: P0-1.
- **Salin teks dan color picker** membaca render tersensor, bukan gambar asli.
- **Log:** hanya jumlah, ukuran, durasi, mode, nama tipe error.
- **Disk:** riwayat terenkripsi, PNG drag sementara, UserDefaults. `RS_DUMP_SNAPSHOT` hanya `#if DEBUG`; string `RS_*` dan `sandbox-api` tidak ada di binary Release.
- **Runtime:** flag `runtime` ada; `LSEnvironment MallocLargeCache=0` ada; tidak ada framework pihak ketiga.
- **Polar:** `LicenseConfiguration.current`: Debug → sandbox, Release → produksi (org ID dan checkout terisi, tertulis di kode; bukan rahasia).
- **"Menu Edit sementara"** (`EditorController.installEditMenu`): tidak ada text field di editor sejak teks label dihapus. Pintasan editor ditangani jendela. Kandidat hapus setelah dicek.

## 3. Scope vs kode
| Fitur | Spec | Kode | Catatan |
|---|---|---|---|
| Alur inti, HUD, drag, trial, riwayat, shelf, Recall, Open at Login | ya | ya | Auto-delete: jam diulang saat batas diubah (permintaan alvin) |
| Ukuran HUD ringkas/hover, jeda 1 dtk, Genie saat tutup | beda | ya | Disetujui lewat chat; BLUEPRINT masih menulis 420×280 |
| Crop, Blur/Pixelate/Solid Bar, salin teks, panah, kotak, sorot | ya | ya | |
| Pena privasi, Sensor Teks, pena, marker, color picker, zoom | v1.2 §A2 | ya | EDITOR-SPEC §11 belum diperbarui (K5) |
| Teks label, nomor langkah | dihapus | sisa kecil | P3-1 |
| Edit saat OCR gagal | ya | **tidak** | P2-8 |
| Pin to screen | belum disetujui | tidak | Sesuai |
| Jendela editor minimum | 560×380 | 940×380 | Dinaikkan di H5S4 agar toolbar muat |
| Fade tepi shelf | SHELF-SPEC §1.3 | diganti kartu melengkung | Tercatat di log H4S3a |

**Pintasan.** Kode (`EditorController.handleKey`/`handleCommandKey`) cocok dengan AMENDMENTS-v1.2 §A3, termasuk `V` = Select. Tambahan yang belum tercatat: `⌘↩` = Done, `⌘W` = tutup, `⌘C` di luar alat teks = salin gambar. Bentrok dengan EDITOR-SPEC §3.1: `S`, `T`, dan `P` (Pin).

**OCR gagal, perilaku sekarang:** tidak menyalin apa pun, clipboard utuh, HUD oranye "Couldn't read text. Nothing was copied.", tanpa tombol Edit. **Koreksi untuk AMENDMENTS-v1.2 §A6:** BLUEPRINT §5 di repo sudah menulis "Tidak menyalin apa pun", jadi sama dengan log H3S1 dan kode. Yang belum sesuai hanya EDITOR-SPEC §2.3.

## 4. Baseline
Release-uji arm64, layar 1440×900 pt @2x, instance uji terpisah, pemicu lewat menu. "Ringan" = 5 baris teks (4 temuan); "padat" = 144 baris (144 temuan).

| RAM (`phys_footprint`) | MB |
|---|---|
| (a) 25 dtk setelah launch | 26 |
| (b) 12 redaksi ringan, 12 dtk setelah tutup | **45** |
| (c) + 10× buka-crop-Done (10/10 terbuka) | **48** |
| (d) + color picker + zoom, lalu tutup | **48** |
| 12 redaksi padat, 12 dtk / 60 dtk | **69 / 69** |
| 30 redaksi campuran (10 padat) | 64 |
| HUD tampil / editor live terbuka | 87 / 107 |
| Color picker aktif / + zoom | 93 / 113 |
| Puncak: capture ringan / editor + alat teks / capture padat | 158 / **221** / 361 |

| Latensi, n = 10 | Median | p90 | Maks |
|---|---|---|---|
| 400×300 pt | 307 ms | 349 ms | 1281 ms (run pertama) |
| 1440×900 pt (= layar penuh), ringan | 538 ms | 647 ms | 731 ms |
| 1440×900 pt, padat | 1848 ms | 1989 ms | 2011 ms |

CPU idle (`top`, 1 sampel 30 dtk): 0,0%, idle wakeup 0. `leaks` setelah seluruh skenario: 0.

**Batas pengukuran**
- Latensi diambil dari log app (`redaction done … ms`, mulai setelah seleksi dilepas sampai clipboard ditulis), bukan dari trace signpost.
- Layar terbesar yang tersedia 2878×1798 px, jadi "1440×900" dan "layar penuh" adalah ukuran yang sama. 5K belum diukur.
- Zoom mencapai 229% (dibaca dari layar pada uji padat), bukan 400%. Tingkat zoom pada (d) tidak terbaca.
- Capture dipicu tepat saat shelf menutup, sehingga animasinya bisa menambah latensi.
- CPU diukur 30 dtk, bukan rata-rata 60 dtk penuh.

## 5. Utang
| Item | Asal | Status | Otomatis? | Butuh dari alvin |
|---|---|---|---|---|
| Multi-layar, layar non-Retina | H1S2, H2S1, H4S3a, H5S1 | terbuka | tidak | Monitor eksternal |
| Fallback `SCStream` macOS 13 | H2S1 | terbuka | tidak | VM/Mac macOS 13 |
| Fokus TextEdit, pindah Space, outline hover | H3S2 | terbuka | sebagian | Cek visual |
| Drag ke Slack/Gmail/Discord/WhatsApp/Finder | H4S1, H4S2 | terbuka | Finder saja | Coba di tiap app |
| `nettop`/LuLu | H4S1 | sebagian: 0 koneksi pada satu sampel `nettop` | ya | Cek LuLu bila dipakai |
| Reduce Motion, HUD OCR gagal | H4S2 | terbuka | tangkapan layar ya, gerak tidak | Cek visual |
| Open at Login nyata | H4S3a | terbuka | tidak (mengubah Login Items) | Nyalakan, cek System Settings |
| Genie terbalik | H4S3a | Genie shelf disetujui; drop gagal perlu konfirmasi | tidak | Konfirmasi |
| RAM setelah revisi UI | H4S3a | **terukur: 45–48 MB ringan, 69 MB padat** | ya | – |
| Notarisasi | H4S3b | tidak tersedia | tidak | Developer ID |
| Leaks 5 menit | H4S3b | `leaks` 0 sekarang; rekaman 5 menit di Fase 2 | ya | – |
| RAM Intel native | H4S3b | terbuka | tidak | Mac Intel |
| Smoke test Mac bersih | H4S3b | terbuka | tidak | Akun/Mac lain |
| Aktivasi Polar produksi | H4S3b | terbuka | tidak | Key asli |
| Tangkapan 5K | H5S1 | terbuka | fixture sintetis | Layar 5K |
| Jalur OCR gagal → editor | H5S2 → H5S5 | terbuka (P2-8) | ya | K1 |
| Salin teks pada tangkapan nyata | H5S3 | alvin: "uji manual selesai", tanpa rincian | – | Konfirmasi |
| Uji interaktif anotasi | H5S4 | menunggu alvin | sebagian | Coba A/R/H + `⇧` |
| RAM H5S4, color picker, zoom | H5S4, H5S6 | **terukur (§4)** | ya | – |
| H5S5 | – | belum dijalankan | sebagian | – |

## 6. Usulan Fase 1
1. Gabung amandemen A–C, dengan koreksi §A6 (bagian 3) dan perintah Release universal (P3-6).
2. Perbaiki P0-1 + 3 test (bila K2 disetujui).
3. Hapus kode mati (P3-1), ganti `NSLog` (P3-2), batasi pengukur jeda ke Debug (P2-3, menghilangkan 2 warning).
4. Tiga force-unwrap → `guard` dengan fallback yang sudah ada (`nil`).
5. Pecah file:
   - `EditorDocument` → `+Zoom`, `+Items`, `+Text`, `+Picker`.
   - `EditorCanvasView` → `+Mouse`, `+Shapes`, `+Loupe`; `EditorCanvas` ke file sendiri.
   - `ShelfController` → `+Genie` (potret), `+Flyout`, `+Keyboard`, `+Drag`.
   - Tipe kedua di 10 file P2-11.
6. Logika murni + test: pemetaan pintasan editor, signature potret shelf, batas zoom/persen, ukuran goresan ↔ slider, letak HUD terjangkar dan jepitan layar.
7. Satukan konfigurasi OCR (P3-5).

## 7. Keputusan alvin
| # | Pertanyaan | Rekomendasi |
|---|---|---|
| K1 | OCR gagal: tetap "tidak menyalin apa pun", dan bangun tombol Edit di HUD sesuai EDITOR-SPEC §2.3? | Ya, keduanya; tombol Edit di Fase 3 |
| K2 | P0-1 diperbaiki di Fase 1 walau fase itu "tanpa perubahan perilaku"? | Ya, sebagai commit kode pertama |
| K3 | `get-task-allow`: perbaiki `project.yml` di Fase 1, dan ganti DMG 1.0.0 atau tunggu 1.1.0? | Perbaiki di Fase 1; bila 1.0.0 sudah dibagikan ke orang lain, tarik sampai 1.1.0 siap |
| K4 | Gerbang RAM: apakah halaman padat ikut syarat < 50 MB? | Ya, sejak Fase 2; Fase 1 memakai beban ringan (≤ 46 MB) |
| K5 | Pena dan marker resmi masuk scope (dulu dilarang EDITOR-SPEC §11)? | Ya |
| K6 | Jumlah Mac per lisensi (situs: 3) = activation limit di Polar? | Cek dashboard Polar sebelum Fase 4a |

## 8. Status setelah H6S1
Selesai: P0-1, P1-4 (build berikutnya; DMG 1.0.0 lama belum diganti), P2-1, P2-2, P2-3, P2-11, P3-1, P3-2, P3-5, P3-6. Sisanya tetap di fase yang tertulis. Keputusan alvin K1–K6: sesuai rekomendasi; limit Polar 3 Mac dikonfirmasi.

## 9. Status setelah H6S2
Selesai: P1-1, P1-2, P2-4, P2-6. P1-3 sebagian: 1848 → 1617 ms, sisanya waktu Vision. Angka lengkap: `docs/PERF-H6.md`.

## 10. Status setelah H6S3
Selesai: P2-5, P2-7, P2-8, P2-9, P2-10, P2-12, P3-3, P3-4. Detail: `docs/FEATURES.md` §20.
