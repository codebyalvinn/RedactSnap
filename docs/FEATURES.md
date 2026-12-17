# RedactSnap v1.0 — Laporan Fitur

> Status per 2026-12-15 (commit `d64f39f`, H4S3a menunggu persetujuan user). Sumber scope: `CLAUDE.md` dan `docs/BLUEPRINT.md`. Laporan ini menjelaskan **apa** yang ada, **di mana** kodenya, dan **bagaimana** sistemnya bekerja.
> Legenda status: ✅ selesai dan terverifikasi · ◐ selesai, menunggu uji/persetujuan user · ☐ belum.

## Ringkasan

RedactSnap adalah utilitas menu bar macOS (tanpa ikon Dock, tanpa jendela utama). `⌘⇧X` → pilih area layar → teks sensitif otomatis diblur → hasil langsung ada di clipboard dan tampil di Quick-HUD kecil. Semua proses **100% lokal**; satu-satunya lalu lintas jaringan adalah aktivasi lisensi saat tombol Activate ditekan.

| Aspek | Nilai |
|---|---|
| Platform | macOS 13+ (Intel + Apple Silicon, universal) |
| Teknologi | Swift 5 mode, AppKit + SwiftUI, ScreenCaptureKit, Vision, CoreImage, CryptoKit, Carbon (hotkey) |
| Dependensi pihak ketiga | Nol |
| Entitlements | Tidak ada (tanpa sandbox, tanpa `network.client`) |
| Bundle ID | `com.redactsnap.app` |
| Anggaran RAM idle | < 50 MB (45 MB pada build Release-uji sebelum revisi UI terakhir, setelah 12 redaksi + 10× buka/tutup shelf; **perlu diukur ulang**) |
| Tes otomatis | 159 test, 0 gagal |
| Proyek | XcodeGen (`project.yml`); `.xcodeproj` tidak pernah diedit manual |

## Peta status

| Fitur | Status |
|---|---|
| 1. Hotkey global & ikon menu bar | ✅ |
| 2. Izin Screen Recording (modal) | ✅ |
| 3. Seleksi area | ✅ |
| 4. Capture ScreenCaptureKit | ✅ (non-Retina & macOS 13 belum diuji nyata) |
| 5. OCR & deteksi pola sensitif | ✅ |
| 6. Blur CoreImage & clipboard | ✅ |
| 7. Quick-HUD interaktif | ◐ (cek user: mengetik di TextEdit, pindah Space) |
| 8. Drag-out | ◐ (cek user: Slack/Gmail/Discord/WhatsApp/Finder) |
| 9. Trial & lisensi (Polar) | ◐ (produksi butuh org ID + checkout URL) |
| 10. Snap Shelf + flyout + Genie drag | ◐ |
| 11. Riwayat terenkripsi (format v2) | ◐ |
| 12. Recall HUD, Guide, Open at Login, toast | ◐ |
| 13. Animasi & aksesibilitas | ◐ |
| 14. Hardening, notarisasi, DMG (H4S3b) | ◐ |

---

## 1. Hotkey global & ikon menu bar

**Perilaku.** `⌘⇧X` bekerja dari aplikasi mana pun, tanpa izin Accessibility. Ikon merek `MenuBarIcon` (PDF vektor, template; sebelumnya `eye.slash.fill`, ikut mode terang/gelap) ada di menu bar. Bila hotkey gagal didaftarkan, baris "⌘⇧X unavailable" muncul di flyout. Titik kuning kecil di ikon menandai izin Screen Recording belum diberikan.

**Sistem.** Carbon `RegisterEventHotKey` (nol dependensi). Ada dua instance `HotKeyManager` (`⌘⇧X` id 1, `⌥⌘X` id 2) yang berbagi satu event handler tipe; handler memilah lewat `EventHotKeyID`. **Riwayat bug:** saat digeneralisasi (H4S3a), dua argumen closure handler tertukar sehingga `⌘⇧X` membuat app crash (`EXC_BAD_ACCESS`); diperbaiki di `d64f39f`. Jalur event hotkey sungguhan tidak tercakup test otomatis (menekan hotkey juga memicu app terpasang), jadi diverifikasi manual oleh user. Titik izin adalah subview di tombol status item, bukan digambar ke ikon, agar ikon tetap template. `⌘⇧X` baru saat HUD lama masih tampil akan menutup HUD lama.

**Penempatan.**
| File | Peran |
|---|---|
| `App/RedactSnapApp.swift` | `@main` + `NSApplicationDelegateAdaptor` |
| `App/AppDelegate.swift` | Orkestrasi: hotkey → izin → lisensi → seleksi → pipeline → HUD → riwayat |
| `App/HotKeyManager.swift` | Registrasi Carbon |
| `App/AppState.swift` | Penanda "modal izin sudah pernah tampil", ketersediaan hotkey |
| `UI/MenuBar/StatusItemController.swift` | Status item, titik izin, membuka panel |

---

## 2. Izin Screen Recording

**Perilaku.** Muncul **sekali** saat `⌘⇧X` pertama ditekan tanpa izin (bukan saat launch). Tiga langkah: *intro* → *menunggu* (setelah user membuka System Settings) → *restart* (macOS meminta relaunch). "Not Now" menutup modal; jalur ulang lewat item "Grant Screen Recording…" di panel. Isinya menjelaskan: hanya area yang di-drag yang ditangkap, OCR berjalan di Mac ini, tanpa akun/analytics/tracking.

**Sistem.** Preflight izin di-cache per proses, sehingga perubahan izin dideteksi lewat polling proses anak (`ScreenAccessProbe`). Setelah izin diberikan, modal berganti ke tombol Restart dan app relaunch.

**Tampilan.** Jendela kaca (glassmorphism): latar `VisualEffectView` + putih lembut + dua semburat biru muda yang bergeser pelan; demo kecil yang menampilkan teks ter-blur bergantian; tiga kartu poin dengan animasi masuk berurutan; tombol primer biru solid, sekunder garis tepi biru.

**Penempatan.** `Core/Capture/PermissionGate.swift`, `Core/Capture/ScreenAccessProbe.swift`, `UI/Permission/` (`PermissionWindow`, `PermissionView`, `PermissionModel`, `PermissionStep`, `RedactionDemo`), serta komponen bersama di `UI/Shared/` (`GlassBackdrop`, `HeroIcon`, `FeatureCard`, `CapsuleButtonStyle`, `ModernWindowStyle`).

---

## 3. Seleksi area

**Perilaku.** Satu overlay borderless per layar, dim hitam 25% yang memudar masuk, kursor crosshair. Drag menggambar persegi panjang terang dengan label ukuran `W × H` (kapsul) di pojok kanan bawah. Batal dengan `Esc`, klik kanan, atau seleksi < 8×8 pt. Seleksi dikunci ke layar tempat drag dimulai.

**Sistem.** Overlay memakai `CALayer` (bukan `draw(_:)`, yang menahan ±151 MB). Hasilnya `Selection` berisi `CGRect` global (pt). Konversi global → koordinat lokal display menangani monitor dengan origin negatif (`CaptureGeometry`, `SelectionGeometry`). Tidak ada overlay yatim setelah selesai.

**Penempatan.** `Core/Capture/SelectionOverlayController.swift`, `SelectionOverlayWindow.swift`, `SelectionView.swift`, `Selection.swift`, `SelectionGeometry.swift`.

---

## 4. Capture layar

**Perilaku.** Area terpilih ditangkap pada resolusi Retina penuh (400×300 pt → 800×600 px; non-Retina 400×300 px). Jendela milik RedactSnap (overlay, HUD, panel) tidak ikut tertangkap.

**Sistem.** macOS 14+: `SCScreenshotManager.captureImage`. macOS 13: fallback `SCStream` satu frame (`StreamFrameGrabber`). `SCContentFilter` mengecualikan aplikasi RedactSnap; `sourceRect` = seleksi; ukuran output = pt × `backingScaleFactor`. Capture dilakukan lebih dulu, sebelum OCR, agar layar masih seperti saat diseleksi.

**Penempatan.** `Core/Capture/ScreenCapturer.swift`, `StreamFrameGrabber.swift`, `CaptureRequest.swift`, `CaptureGeometry.swift`, `CaptureError.swift`.

---

## 5. OCR & deteksi pola sensitif

**Perilaku.** Teks dikenali lokal (Apple Vision, en-US) lalu dicocokkan ke lima kategori: **email, API key/token, nomor telepon, kartu kredit (lolos Luhn), IPv4** (oktet ≤ 255). Token acak panjang (entropi tinggi, ≥ 24 karakter) juga ditandai. Bounding box berada di level token, bukan seluruh baris. Baris teks biasa tetap dikenali (untuk diblur manual lewat HUD).

**Sistem.** `TextRecognizer` (konfigurasi Vision persis skill, timeout 3 dtk) → `SensitivePatterns` → `CoordinateMapper` (Vision bottom-left → top-left; contoh uji: box `(0.1, 0.2, 0.3, 0.1)` pada 1000×500 → `(100, 350, 300, 50)`) → `DetectedRegion { rect, category?, isRedacted }`. OCR pertama sangat lambat (±20 dtk memuat model) sehingga **warm-up dilakukan saat launch** (`OCRWarmUp`); bila belum siap, HUD menampilkan "preparing". OCR gagal/timeout berarti **tidak ada yang disalin** (jangan pernah menyalin gambar tanpa sensor).

**Privasi.** Teks hasil OCR dan string yang cocok **tidak pernah** masuk log; hanya jumlah dan kategori.

**Penempatan.** `Core/Redaction/TextRecognizer.swift`, `TextRecognizerError.swift`, `SensitivePatterns.swift`, `SensitiveCategory.swift`, `SensitiveMatch.swift`, `CoordinateMapper.swift`, `DetectedRegion.swift`, `OCRWarmUp.swift`, `SingleResume.swift`.

---

## 6. Blur CoreImage & clipboard

**Perilaku.** Setiap region sensitif diblur dengan tepi tegas (tanpa halo transparan). Hasil langsung ditulis ke clipboard (PNG + TIFF) sebelum HUD muncul. Target waktu < 1,0 dtk (terukur 219–478 ms pada area sampai 2876×1796 px). Tanpa temuan: gambar asli tetap disalin dan HUD berkata "No sensitive data detected".

**Sistem.** Radius blur = `max(14, 0,4 × tinggi kotak)` px, padding 5 px; urutan clamp → blur → crop → composite. `CIContext` dibuat lazy tanpa cache perantara dan `clearCaches()` setelah render. Pipeline berjalan di `autoreleasepool` dan `Task.detached`. TIFF dikompresi LZW (tanpa kompresi, ±20 MB per layar penuh tertahan di RAM). `Info.plist` men-set `MallocLargeCache=0` agar buffer besar tidak ditimbun malloc. Skala disimpan sebagai DPI (Retina = 144) sehingga hasil tempel tajam dan seukuran asli.

**Penempatan.** `Core/Redaction/BlurRenderer.swift`, `RedactionPipeline.swift` (termasuk `compose` untuk toggle), `PasteboardWriter.swift`, `RedactionResult.swift`, `RedactionOutcome.swift`, `RedactionError.swift`.

---

## 7. Quick-HUD interaktif

**Perilaku.**
- **Tata letak:** pojok kanan bawah layar yang memuat kursor, margin 20 pt. Lebar mengikuti rasio gambar (min 200 pt); pratinjau lanskap maks 420×280 pt, potret sampai tinggi 440 pt tanpa ruang kosong. Bezel 6 pt, sudut 14 pt, border 0,5 pt.
- **Header:** "N redacted · Copied ✓" dengan ikon status dan tombol tutup `×`.
- **Kotak deteksi:** sensitif = blur aktif + outline merah 1,5 pt; klik → unblur (outline putus-putus abu); klik lagi → blur. Baris teks biasa: outline abu saat hover, klik → ikut diblur. Hit target minimal 12×12 pt. Setiap toggle merender ulang dan menulis ulang clipboard, jadi **`⌘V` selalu sama dengan yang terlihat di HUD**.
- **Tidak mencuri fokus:** panel non-aktivasi; mengetik di app lain tetap berjalan.
- **Auto-dismiss:** 8 dtk setelah kursor keluar; dijeda saat hover dan saat drag.
- **Tampil di mana saja:** semua Space dan di atas app fullscreen.
- **Animasi:** hasil yang sudah diblur "terbang" dari area seleksi ke pratinjau (±0,46 dtk, pegas teredam); HUD masuk dengan fade + slide 8 pt (0,18 dtk).
- **Reduce Transparency:** latar menjadi warna solid. **Reduce Motion:** hanya fade, tanpa terbang/pegas/Genie.

**Sistem.** `HUDModel` memegang gambar asli dan region selama HUD hidup, dan **melepas semuanya saat HUD ditutup** (contentView = nil). Render toggle berjalan di background; hanya klik terakhir yang menulis. Redaksi baru men-supersede render lama agar hasil telat tidak menimpa clipboard. `HUDLayout` berisi ukuran murni yang bisa diuji. `onCommit` menyamakan entri Snap Clipboard setelah toggle.

**Penempatan.** `UI/HUD/`: `HUDPresenter` (siklus hidup, auto-dismiss), `QuickHUDPanel` (NSPanel `.nonactivatingPanel`, level `.floating`, `.canJoinAllSpaces` + `.fullScreenAuxiliary`), `HUDContentView`, `HUDModel`, `HUDLayout`, `HUDBackground`, `HUDCloseButton`, `HUDStatus`, `RegionOverlayView`, `RegionGeometry`, `AutoDismissTimer`, `HoverTracker`, `FirstMouseHostingView`, `FlightAnimator`, `TransientOverlayWindow`.

---

## 8. Drag-out

**Perilaku.** Gambar pratinjau dapat ditarik langsung ke Slack, Chrome (Gmail), Discord, WhatsApp, atau Finder. Saat kursor meninggalkan jendela HUD, HUD menutup sementara dengan efek **Genie** menuju **pojok kanan-bawah layar** (tempat HUD berada). Drop berhasil → HUD ditutup. Drop gagal atau `Esc` → HUD kembali dari pojok yang sama dan clipboard tidak berubah. Klik biasa (tanpa drag) pada gambar tetap men-toggle kotak. Drag diblokir selama render toggle berlangsung agar gambar lama yang belum disensor tidak terbawa.

**Sistem.** `DragSourceNSView` mengimplementasikan `NSDraggingSource` (operasi `.copy`) dan menulis **PNG + URL file sementara** ke pasteboard drag. Gambar drag mengecil sampai ≤ 150 pt saat keluar jendela. Genie dibuat dari irisan Core Animation dengan tepi berbagi (API publik saja, 60 irisan). File sementara dibersihkan saat launch dan quit (`DragFileStore`).

**Penempatan.** `UI/HUD/DragSourceView.swift`, `DragSourceNSView.swift`, `DragPhase.swift`, `DragFileStore.swift`, `GenieAnimator.swift`, `GenieGeometry.swift`.

---

## 9. Trial & lisensi (Polar)

**Perilaku.**
- **Trial:** 20 redaksi gratis; berkurang hanya pada redaksi yang benar-benar sampai di clipboard (bukan saat batal/gagal). Habis → `⌘⇧X` membuka jendela lisensi.
- **Jendela lisensi:** kolom key (mendukung paste `⌘V`), tombol **Buy** (membuka halaman checkout), tombol **Activate**. Pesan error jelas: key salah, key dicabut/limit aktivasi, input tidak valid, atau offline ("Check your connection") tanpa crash. Sukses → "Licensed ✓" yang bertahan setelah restart.
- **Menu:** baris "Trial: N of 20 left" atau "Licensed ✓"; "Enter License Key…" disembunyikan bila sudah berlisensi.

**Sistem.** `LicenseGate` adalah satu-satunya penentu boleh/tidaknya redaksi. `PolarLicenseProvider` memanggil `POST /v1/customer-portal/license-keys/activate` (body: `key`, `organization_id`, `label` = nama Mac), tanpa header auth, memakai `URLSession` ephemeral. Respons 200 = sukses (ID aktivasi disimpan), 403 = dicabut/limit, 404 = key tidak dikenal, 422 = input salah. Hanya ID aktivasi yang disimpan (UserDefaults), bukan key. **Kode jaringan hanya ada di `Licensing/`** dan hanya dipicu tombol Activate; tidak ada koneksi saat idle. Build Debug memakai sandbox Polar; **build Release sengaja belum dikonfigurasi** (Activate menampilkan "Licensing isn't set up in this build") sampai org ID dan URL checkout produksi tersedia.

**Penempatan.** `Licensing/`: `TrialCounter`, `LicenseStore`, `LicenseGate`, `LicenseProvider` (protokol), `PolarLicenseProvider`, `LicenseConfiguration`, `LicenseActivation`, `LicenseError`, `LicenseModel`, `LicenseView`, `LicenseWindow`.

---

## 10. Snap Shelf (klik ikon menu bar)

*Menggantikan panel vertikal sebelumnya (H4S2). Spesifikasi: `docs/SHELF-SPEC.md` §1.*

**Perilaku.** Klik ikon membuka **Snap Shelf**: jendela kaca horizontal 540 pt, tengah di bawah ikon (dijepit ke layar), berisi kartu snap 226×150 pt yang di-scroll ke samping. Header kiri "N snaps · auto-delete 1 h" (berganti "Snap deleted · Undo ⌘Z" selama 5 dtk setelah menghapus), kanan tombol `menu ›`.
- **Kartu:** thumbnail `aspectFill`, kilap kaca di sudut, **bingkai kaca semi-transparan (gradien putih-biru muda, tembus) bila terpilih**, naik 2 pt saat hover dengan tombol Copy dan Delete. **Label wajib** (kapsul semi-opaque di dalam gambar): titik status (merah = ada redaksi, abu = bersih, hijau = baru disalin) + "N redacted" / "Clean" + "· App · usia"; entri lama menampilkan "Unknown". Klik kartu = salin ulang (PNG + TIFF) dan label menjadi "Copied ✓" 1,4 dtk.
- **Scroll:** trackpad bawaan; **roda mouse vertikal diterjemahkan ke horizontal** (monitor `scrollWheel` selama shelf terbuka). **Layar gulir melengkung (gaya lipat iPhone Duo):** kartu yang mendekati tepi jendela melebar ke luar lewat perspektif 3D (sisi luar membesar dan mendekat ke penonton, sisi yang menghadap tengah jadi sumbu) dan dikaburkan **progresif di dalam kartu itu sendiri**: tajam di sisi dalam, makin kabur ke sisi luar (`ShelfCurve`, murni dan teruji; dua salinan kartu dengan mask komplementer). Kartu di zona tengah tetap tajam dan rata. Reduce Motion mematikannya. Kartu yang terlalu miring tidak menerima klik/drag.
- **Keyboard:** `← →` pilih kartu (auto-scroll), `↩` salin, `⌫` hapus, `⌘Z`/`⇧⌘Z` undo/redo, `↑ ↓` membuka dan menavigasi flyout, `↩` menjalankan, `Esc` menutup, `⌘Q` keluar.
- **Kosong:** "No recent snaps. Press ⌘⇧X to redact an area." atau "Snap history is off."
- **Tutup:** klik di luar, `Esc`, klik ikon lagi, pindah Space, aksi apa pun, atau memulai seleksi baru. Semua isi (thumbnail) dilepas dan `malloc_zone_pressure_relief` dipanggil 1 dtk kemudian (`MemoryRelief`).

**Flyout `menu ›`.** Jendela kaca 248 pt di kanan shelf (pindah ke kiri bila tidak muat). Hover 0,12 dtk membuka; keluar dari tombol **dan** flyout menutup setelah 0,25 dtk; klik mengunci, klik lagi melepas (`FlyoutLogic`, murni dan teruji). Isi: Redact Area `⌘⇧X` · Open Recall HUD `⌥⌘X` · Trial: N of 20 left + **Buy** (hanya trial dan bila URL checkout ada) · Enter License Key… (hanya belum berlisensi) · Auto-delete (pilihan) · **Open at Login** (switch) · Clear History… · Guide `›` · About (menampilkan status lisensi di credits) · Quit `⌘Q`.

**Drag dari kartu + Genie.** Kartu meredup 40% saat didrag (PNG + URL file sementara). Begitu kursor keluar dari shelf, **seluruh shelf di-Genie mengerut ke ikon menu bar** (bukan ke kursor; arah vertikal membuat bentuk corong tetap mulus), flyout memudar, dan auto-close dikunci. Drop berhasil → shelf tetap tertutup. Drop gagal atau `Esc` → **Genie terbalik**: shelf keluar lagi dari **ikon menu bar**, ikon berdenyut sekali (1 → 1,15 → 1), shelf muncul lagi dengan kartu yang sama terpilih; clipboard tidak berubah. Reduce Motion: tanpa Genie dan denyut, hanya fade.

**Sistem.** `ShelfController` mengelola tiga `MenuPanel` (shelf, flyout, Guide), monitor klik/scroll/Space, dan drag; `ShelfModel` menyimpan pilihan, status salin, dan logika hapus/undo. Letak ditentukan `PanelPlacement` (murni, teruji termasuk layar origin negatif). `HotKeyManager` kini mendukung beberapa hotkey (`identifier` membedakannya).

**Penempatan.**
| File | Peran |
|---|---|
| `UI/SnapClipboard/ShelfController.swift` | Siklus hidup shelf/flyout/Guide, keyboard, monitor, drag + Genie |
| `UI/SnapClipboard/ShelfView.swift`, `ShelfCardView.swift`, `FlyoutView.swift`, `GuideView.swift` | Tampilan |
| `UI/SnapClipboard/ShelfModel.swift`, `FlyoutLogic.swift`, `PanelPlacement.swift` | Keadaan dan logika murni |
| `UI/SnapClipboard/MenuPanel.swift`, `MenuPanelBackground.swift`, `MenuRow.swift` | Panel non-aktivasi, kaca, baris menu |
| `Core/History/ShelfNavigation.swift` | Navigasi kartu dan konversi roda mouse |
| `UI/HUD/GenieGeometry.swift` | Tujuan Genie berupa titik: ikon menu bar (shelf, `destination(statusItemFrame:)`) atau pojok kanan-bawah layar (HUD/Recall, `destination(cornerOf:)`), `dropRect` |
| `UI/MenuBar/StatusItemController.swift` | Ikon, titik izin, denyut, About |

## 11. Riwayat terenkripsi (Snap Clipboard)

*Disetujui user 2026-12-15 (pengecualian dari larangan riwayat); isi data tetap, format diperbarui ke v2 di H4S3a.*

**Perilaku.** Setiap hasil redaksi disimpan; toggle di HUD memperbarui entri yang sama (isi riwayat = isi clipboard). **Auto-delete** (di flyout): *Don't keep*, 5 / 15 / 30 menit, **1 jam (default)**, *On quit*; tersimpan di UserDefaults (`snapRetention`). Maks 30 gambar. **Undo/Redo hapus** sampai 10 langkah; "Clear History…" satu langkah undo.

**Penyimpanan.**
| Hal | Detail |
|---|---|
| Lokasi | `~/Library/Caches/com.redactsnap.app/SnapClipboard/` (folder 0700, file 0600) |
| Nama file | `<uuid>.<epoch>.<jumlah>.snap` (tanpa nama app) |
| Isi (terenkripsi AES-256-GCM, CryptoKit) | **v2:** `[0x02][panjang nama 2 byte][nama app UTF-8][PNG]`; **v1:** PNG polos tetap terbaca (nama app "Unknown") |
| Nama app sumber | `frontmostApplication` saat hotkey ditekan (sebelum overlay); hanya di dalam payload terenkripsi, tidak di nama file, tidak di log |
| Kunci | 256-bit acak di Keychain (`AfterFirstUnlockThisDeviceOnly`); tanpa kunci = tidak menyimpan apa pun |
| RAM | Hanya metadata; thumbnail (452 px, ImageIO) dibuat lazy untuk kartu terlihat dan dilepas saat shelf ditutup |

**Penghapusan.** *Hapus* menandai sebagai "sampah" (bisa di-undo). Terhapus sungguhan bila jatuh dari tumpukan undo, kedaluwarsa, melebihi 30 gambar, app quit, atau mode *Don't keep*/*On quit*. Pembersih jalan tiap 30 dtk, saat shelf dibuka, saat launch/quit, dan saat pengaturan berubah.

**Penempatan.** `Core/History/`: `SnapHistory` (logika), `SnapStore` (`DiskSnapStore`, `InMemorySnapStore` Debug), `SnapCipher`, `SnapKeyProvider`, `SnapEntry`, `SnapPayload` (format v1/v2), `SnapCard`, `SnapRetention`. Tes: `Tests/SnapHistoryTests.swift`, `Tests/ShelfTests.swift`.

## 12. Recall HUD, Guide, Open at Login, toast

**Recall HUD (`⌥⌘X`).** Hotkey Carbon kedua (gagal registrasi → flyout menampilkan "unavailable"). Membuka Quick-HUD mode riwayat di pojok kanan bawah dengan entri terbaru: header "N redacted" + "App · W×H · usia" + "1 / 5" + `[×]`; tombol bulat `‹ ›` dan `← →`; **Copy ↩** dan **Delete ⌫**; drag-out sama dengan HUD biasa (Genie ke pojok kanan-bawah layar, gagal → kembali dari pojok itu). **Tanpa kotak toggle** (gambar asli tanpa sensor tidak pernah disimpan). Auto-dismiss 8 dtk (jeda saat hover/drag), `Esc` atau klik luar menutup, `⌥⌘X` lagi = tutup. Riwayat kosong → "No recent snaps · ⌘⇧X to redact" selama 2 dtk. Berkas: `UI/Recall/` (`RecallController`, `RecallModel`, `RecallView`).

**Guide.** Baris Guide di flyout (berakhiran `›`) membuka jendela kaca daftar pintasan di samping flyout, dengan logika hover/kunci yang sama (`FlyoutLogic`). Isi mencakup `⌘⇧X`, `⌥⌘X`, `← →`, `Esc`, klik kotak, drag, `⌘V`, `⌘Z`, `⇧⌘Z`.

**Open at Login.** Switch di flyout memakai `SMAppService.mainApp` (`App/LoginItem.swift`), **default off**. Status dibaca ulang setiap flyout dibuka (user bisa mengubahnya di System Settings › Login Items); bila sistem menolak, switch kembali ke keadaan sebenarnya dan muncul pesan "Couldn't change Login Items".

**Toast launch pertama.** Sekali per instalasi (penanda `hasShownLaunchToast` di defaults): panel kecil di bawah ikon selama 6 dtk, "RedactSnap lives here. Press ⌘⇧X to redact an area." + tombol Open at Login. Bukan onboarding multi-halaman (`UI/SnapClipboard/LaunchToast*`).

## 13. Desain, animasi & aksesibilitas

**Palet (selaras landing page).** Latar `#FBFBFD`, teks `#262629`, aksen tunggal biru `#3C85E2` (`#5B9BF0` di mode gelap), biru muda `#C5D7F1` untuk semburat latar, hijau `#74CB79` untuk status berhasil, merah hanya untuk kotak yang diblur. Tanpa ungu/pink. Sumber tunggal: `UI/Shared/Brand.swift`; `AccentColor` aset juga diset ke biru ini. Tipografi: SF sistem.

**Animasi.** Semua interaksi dianimasikan lewat `Motion` (durasi/kurva terpusat): pegas pada hover tombol, kartu izin masuk berurutan, baris Snap Clipboard masuk/keluar, panel dan Guide fade + slide, HUD terbang dan Genie.

**Aksesibilitas.** Mengikuti Light/Dark; **Reduce Motion** mematikan gerak (hanya fade); **Reduce Transparency** mengganti kaca dengan warna solid; ikon dekoratif disembunyikan dari VoiceOver, tombol punya label ("Undo delete", "Delete all", dst.), baris riwayat berperan tombol dengan petunjuk.

**Penempatan.** `UI/Shared/` (`Brand`, `Motion`, `Layout`, `AccessibilityOverrides`, `VisualEffectView`, `GlassBackdrop`, `ModernWindowStyle`, `CapsuleButtonStyle`, `FeatureCard`, `HeroIcon`).

---

## 14. Alat uji (hanya build Debug)

Semua hook berikut tidak aktif di Release.

| Variabel lingkungan | Fungsi |
|---|---|
| `RS_PREVIEW` | `permission`, `permission-waiting`, `permission-restart`, `license`, `license-error`, `license-activated`, `menu-trial`, `shelf`, `shelf-empty`, `shelf-menu`, `shelf-guide`, `recall`, `toast`, `hud`, `hud-expanded`, `hud-clean`, `hud-unreadable`, `hud-preparing`, `editor-live`, `editor-committed`, `editor-unreadable` (gambar contoh sintetis) |
| `RS_PREVIEW_KEY` | Pintasan alat untuk pratinjau editor, mis. `B` |
| `RS_FAIL_OCR` | Paksa OCR gagal, untuk menguji jalur sensor manual |
| `RS_APPEARANCE` | `light` / `dark` |
| `RS_SLOW_MOTION` | Perlambat animasi N× |
| `RS_REDUCE_MOTION`, `RS_REDUCE_TRANSPARENCY`, `RS_INCREASE_CONTRAST` | Paksa mode aksesibilitas |
| `RS_DEFAULTS_SUITE` | Pisahkan trial/lisensi/retensi dan folder riwayat per instance uji |
| `RS_LICENSE_LABEL` | Ganti label perangkat yang dikirim ke Polar |

Instance uji dipicu lewat menu/Accessibility, **bukan** `⌘⇧X`, agar tidak mengenai app yang terpasang.

---

## 15. Privasi, keamanan & batasan

- **Jaringan:** hanya `Licensing/`, hanya saat Activate. Tidak ada telemetri, analytics, atau auto-update.
- **Log:** hanya jumlah dan kategori (`os.Logger`, subsystem `com.redactsnap.app`); tidak pernah isi gambar atau teks.
- **Disimpan di disk:** ID aktivasi lisensi dan hitungan trial (UserDefaults); riwayat gambar terenkripsi (Snap Clipboard, bisa dimatikan); file drag sementara (dibersihkan saat launch/quit). Tidak ada key lisensi yang disimpan; test key tidak pernah masuk repo.
- **Pembatasan scope (BLUEPRINT §6):** tanpa Pixelate/Solid Bar, onboarding multi-halaman, shortcut kustom, Settings window, launch at login, anotasi, mode capture lain, regex kustom, bahasa OCR lain.
- **Repo:** publik di GitHub; riwayat commit tidak memuat atribusi Claude.

## 16. Pengujian & kualitas

- **159 test otomatis** (tanpa jaringan nyata kecuali satu test offline ke `127.0.0.1:1`): pola sensitif (≥ 5 positif + ≥ 3 negatif per kategori), koordinat, blur, pasteboard, geometri capture/seleksi/HUD/Genie, kurva distorsi shelf (`ShelfCurve`), navigasi shelf, logika flyout, penempatan panel, payload riwayat v1/v2, model HUD, drag-out, trial, parsing respons Polar, model lisensi, model izin, Snap Clipboard.
- **Terverifikasi otomatis di app nyata:** ketikan tetap masuk saat HUD tampil; toggle dan restore clipboard identik; drag berhasil/gagal/`Esc`; 12 dari 12 drop diterima; auto-dismiss ±8,7 dtk; aktivasi Polar sandbox; panel menu bar (buka, hapus, undo/redo, salin ulang, retensi, hover/kunci Guide, tutup saat klik di luar/`Esc`).
- **Terverifikasi otomatis (H4S3a, instance uji):** scroll roda mouse → horizontal, ← → ↩ ⌫ ⌘Z ⇧⌘Z, flyout `↓`, drop berhasil/gagal (shelf kembali, clipboard utuh), Recall HUD lewat menu, toast sekali.
- **Revisi UI setelah uji user (2026-12-15):** Genie drag/gagal-drop **dari shelf** memakai ikon menu bar sebagai tujuan/asal, sedangkan **Quick-HUD dan Recall HUD memakai pojok kanan-bawah layar**; shelf juga **membuka dan menutup dengan Genie** dari/ke ikon menu bar (dirender dulu dengan alpha 0 agar thumbnail termuat sebelum dipotret; Reduce Motion: fade); fade tepi diganti distorsi kartu melengkung + kabur progresif; bingkai pilihan kaca semi-transparan. Hanya diverifikasi lewat tangkapan layar statis dan build; gerak animasinya belum dilihat.
- **RAM idle** (`footprint`, setelah ≥ 10 redaksi): 40 MB (H4S2) → 48 MB Debug (panel vertikal) → **46 MB Debug / 45 MB Release-uji** (H4S3a + `MemoryRelief`, sebelum revisi UI terakhir). Release-uji = build Release dengan flag DEBUG + Apple Development agar bisa memakai `RS_DEFAULTS_SUITE`; build Release final tidak boleh dijalankan untuk uji ini karena memakai data trial/riwayat user.

## 17. Hal yang belum dikerjakan / diverifikasi

| Item | Keterangan |
|---|---|
| H3S2 (cek user) | Mengetik di TextEdit saat HUD tampil, pindah Space |
| H4S1 (cek user) | Drag ke Slack/Gmail/Discord/WhatsApp/Finder; `nettop`/LuLu |
| Persetujuan visual H4S2/H4S3a | Shelf, flyout, kartu melengkung, bingkai kaca, Genie ke ikon, Recall HUD |
| Ukur ulang RAM | Setelah revisi UI kartu melengkung (blur ganda per kartu bisa menambah memori) |
| Lisensi produksi | Nilai produksi sudah diisi (`d80e7ff`); aktivasi dengan key asli belum diuji |
| Notarisasi | **Tidak ada** (user tidak punya Developer ID): DMG 1.1.0 ad-hoc tanpa sertifikat; pengguna memakai Open Anyway. Lihat `RELEASE-1.1.0.md` |
| AppIcon | Usulan saya (mata dicoret putih, gradien biru `Brand`) menunggu persetujuan |
| Open at Login | Hanya diuji unit (versi tiruan); belum dicoba di sistem nyata karena mengubah Login Items user. Cek manual: nyalakan di flyout, lihat System Settings › Login Items |
| Uji tertunda | Gerak animasi Genie (ke/dari ikon), kekuatan distorsi saat scroll, Multi-monitor, layar non-Retina, VM macOS 13 (fallback `SCStream`), Reduce Motion secara visual, HUD gagal OCR, drag ke app pihak ketiga, pengaturan "On quit" saat quit sungguhan, panel di layar kedua |
| **H4S3b** | Audit RAM/leak (Instruments 5 menit), uji slice Intel (Rosetta), AppIcon final, sign → notarize → staple → DMG, `BACKLOG.md`, tag `v1.0.0`. Butuh: nama sertifikat Developer ID, profil keychain notarytool, dan nilai Polar produksi |

## 18. Struktur direktori

```
App/                 Entry point, AppDelegate, hotkey, state, defaults, preview Debug
Core/Capture/        Izin, seleksi area, ScreenCaptureKit
Core/Redaction/      OCR, pola sensitif, blur, pipeline, pasteboard
Core/History/        Riwayat terenkripsi, penyimpanan terenkripsi, kunci Keychain
Licensing/           Trial, lisensi Polar, jendela lisensi (satu-satunya kode jaringan)
UI/MenuBar/          Status item
UI/SnapClipboard/    Snap Shelf, flyout, Guide, toast
UI/Recall/           Recall HUD (⌥⌘X)
UI/HUD/              Quick-HUD, drag-out, animasi terbang & Genie
UI/Permission/       Modal izin Screen Recording
UI/Shared/           Palet, motion, komponen kaca bersama
Resources/           Assets.xcassets (AppIcon lines4, MenuBarIcon, AccentColor)
Tests/               159 unit test
Core/Editor/         (v1.1) model editor, undo, geometri, render
UI/Editor/           (v1.1) jendela editor
docs/                BLUEPRINT.md, FEATURES.md (file ini)
.claude/skills/      Panduan teknis per area
project.yml          Spesifikasi XcodeGen
```

## 19. Editor (v1.1, H5S1)

*Spesifikasi: `docs/EDITOR-SPEC.md`. H5S1 = fondasi, pintu masuk, crop, undo. Alat sensor manual (H5S2), salin teks (H5S3), dan anotasi (H5S4) belum ada.*

**Pintu masuk.** Ikon `pencil` di samping Copy pada kartu shelf (hover; `E` pada kartu terpilih), di header Quick-HUD (kiri dari `[×]`, nonaktif selama render toggle), dan **Edit E** di Recall HUD. Shelf/Recall ditutup tanpa Genie saat editor dibuka. Gambar di atas 24 MP atau sisi > 8192 px: tombol nonaktif dengan tooltip "Too large to edit (max 24 MP)".

**Dua mode.** `live` (dari Quick-HUD): gambar asli + kotak OCR diserahkan lewat `EditorHandoff` (`HUDModel.handOffToEditor()` mengosongkan gambar/kotak HUD, tidak ada dua pemilik); kotak bisa di-toggle seperti di HUD. `committed` (dari shelf/Recall): hanya PNG tersensor dari riwayat, status bar "Already redacted", tanpa kotak.

**Jendela.** `EditorWindow` (titled, resizable, full-size content, judul transparan), ukuran = gambar aspect-fit di 70% layar kursor (≤ 1:1, min 560×380, maks 1200×800). Toolbar 44 pt (Select `V`, Crop `C`, ↶ ↷, Cancel, Done), kanvas kaca (`GlassBackdrop`), status bar 24 pt. App tetap `.accessory`; editor mengaktifkan app, mencatat app depan sebelumnya, lalu mengaktifkannya lagi saat tutup (bila user belum pindah sendiri). `NSApp.mainMenu` berisi menu Edit minimal hanya selama editor terbuka. Satu editor sekaligus: bersih → diganti, ada perubahan → dibawa ke depan dan toolbar berkedip.

**Crop.** 8 handle, area luar diredupkan 50%, label "W × H px", min 16 px, `⇧` kunci rasio (sudut), seret di dalam = geser, di luar = bingkai baru. `↩`/ganti alat menerapkan (satu langkah undo), `Esc` membatalkan; ⌘Z pertama di alat Crop membatalkan perubahan bingkai yang belum diterapkan. Non-destruktif selama sesi (koordinat piksel sumber).

**Undo/redo.** `EditHistory<EditorState>` snapshot nilai, maks 100 langkah; satu langkah per toggle kotak dan per crop diterapkan.

**Done / Cancel.** Done (`↩`, `⌘↩`) merender resolusi penuh di background (`EditorRenderer`: kotak OCR aktif lewat `BlurRenderer`, lalu crop; gagal render tidak pernah jatuh ke gambar asli) → clipboard (PNG + TIFF, DPI dipertahankan) → `SnapHistory.replace(id:)` menimpa entri yang sama (epoch dan nama app dipertahankan; entri hilang → entri baru) → tutup. `⌘C` menyalin hasil tanpa menutup. Cancel/`⌘W`/tombol merah/`Esc` dengan perubahan → strip "Discard edits?" (Keep Editing / Discard; tanpa NSAlert). Editor tidak mengurangi trial. Log hanya mode/ukuran/jumlah.

**Memori.** Saat tutup: `contentView = nil`, dokumen (gambar sumber, pratinjau, undo) dilepas, `MemoryRelief`. Pratinjau memakai salinan diperkecil (≤ 2400 px) dengan kotak diskalakan.

**Hasil uji H5S1.** 159 test hijau (ditambah `EditHistoryTests`, `EditorGeometryTests`, `EditorLimitsTests`, `EditorRendererTests`, `SnapHistoryReplaceTests`). Terverifikasi otomatis di instance uji dengan pipeline nyata: HUD → Edit (4 kotak OCR tampil, HUD tertutup), Cancel tanpa perubahan menutup dan fokus kembali ke app sebelumnya; shelf → `E` membuka mode committed; Done menimpa entri (jumlah kartu tetap) dan fokus kembali; crop dengan drag + `↩` → 241 × 151, ⌘Z/⇧⌘Z, strip Discard, toggle kotak, Done → clipboard PNG 241×151. RAM (Release-uji, arm64): editor terbuka di tangkapan layar penuh 99 MB (puncak 151 MB, batas 180); idle setelah 10× buka-crop-Done **47 MB**.
**Belum:** cek visual oleh user, ⌘C/⌘V di text field (baru ada text field di H5S4), tangkapan 5K sungguhan, Space berbeda, layar kedua, jalan OCR-gagal (menunggu sensor manual H5S2).

| File | Peran |
|---|---|
| `Core/Editor/EditorState.swift`, `AutoRegionState.swift`, `ManualRedaction.swift`, `RedactionStyle.swift`, `Annotation.swift`, `AnnotationKind.swift`, `EditorSourceMode.swift`, `EditorHandoff.swift` | Model nilai murni |
| `Core/Editor/EditHistory.swift`, `EditorGeometry.swift`, `CropHandle.swift`, `EditorLimits.swift`, `EditorRenderer.swift` | Undo, geometri, batas, render |
| `UI/Editor/EditorController.swift`, `EditorWindow.swift`, `EditorDocument.swift`, `EditorTool.swift` | Siklus hidup, jendela, pemilik gambar |
| `UI/Editor/EditorView.swift`, `EditorToolbar.swift`, `EditorStatusBar.swift`, `EditorConfirmStrip.swift`, `EditorCanvasView.swift` | Tampilan |
| `UI/HUD/HUDEditButton.swift` | Tombol Edit di header Quick-HUD |

## 20. Kasus tepi dan aksesibilitas (H6S3, 2026-12-16)

Cara cek: **app** = dijalankan otomatis di app nyata (instance uji), **test** = unit test, **kode** = dibaca saja, **alvin** = menunggu cek alvin.

### Kasus tepi
| Kasus | Hasil | Cara cek |
|---|---|---|
| Capture baru saat editor terbuka | Editor tetap ada, HUD tampil | app |
| Edit snap lain saat editor punya perubahan | Editor lama dipertahankan | app |
| `Esc` dengan perubahan | Strip "Discard edits?"; Discard menutup | app |
| HUD hilang saat serah terima ke editor | Timer dibatalkan sebelum serah terima | kode |
| Edit saat toggle HUD masih dirender | Edit nonaktif sampai render selesai | kode |
| Monitor dicabut saat editor terbuka | Diserahkan ke sistem | alvin |
| Space lain / app fullscreen | `moveToActiveSpace` + `fullScreenAuxiliary` | alvin |
| `⌘Q` dengan perubahan di editor | Dibuang tanpa dialog; editor tidak menulis disk | kode |
| Retensi On quit / Don't keep | Tidak berubah | test (On quit, timer); quit sungguhan: alvin |
| Entri riwayat v1 | Terbaca, tersimpan ulang sebagai v2 | test (payload v1/v2) |
| Tangkapan 48×40 px | HUD dan editor terbuka, piksel tajam | app |
| > 24 MP atau sisi > 8192 px | Edit nonaktif | test |
| Crop membuang semua sensor | Boleh; kecuali saat OCR gagal (ditolak) | test |
| Semua kotak dibuka lalu Done | Boleh | kode |
| Riwayat tidak bisa ditulis (kunci Keychain hilang) | Clipboard tetap terisi; editor memberi tahu "Copied, but couldn't save to history" | test (penyimpanan menolak); kunci hilang sungguhan belum |
| Copy Text gagal membaca | "Couldn't read text", tidak ada yang disalin | kode |
| OCR gagal saat capture | Tidak ada yang disalin. HUD menawarkan Edit; `⌘↩`, `⌘C`, `⇧⌘C`, Done ditolak sampai ada sensor manual | app + test |
| Teks berpola yang terpisah spasi (kartu `4111 1111 …`) di snap lama | Tidak ikut tersalin | test |
| Trial habis | Capture membuka jendela lisensi; editor dari riwayat tetap jalan | app |
| Izin ditolak | Modal sekali, lalu titik kuning | diuji di H1S2 |
| Jendela DRM | Gambar hitam apa adanya | belum diuji |
| Hotkey bentrok | Menu menampilkan "unavailable" | kode |

### Aksesibilitas
| Butir | Hasil |
|---|---|
| Label VoiceOver: HUD, shelf, Recall, editor | ✅ dibaca lewat API Accessibility: semua tombol berlabel, nama alat + pintasan; kartu shelf punya aksi Copy, Edit, Delete |
| Label VoiceOver: flyout, izin, lisensi, toast | Dibaca dari kode saja |
| Pengumuman (hasil HUD, item terpilih, pesan editor, error lisensi) | Dibangun; terdengar atau tidaknya: alvin |
| Reduce Transparency | ✅ semua permukaan solid (Light) |
| Increase Contrast | ✅ biru ≥ 6,28:1, garis tepi panel lebih tegas. Teks error berwarna biasa, hanya ikonnya merah/oranye (U2) |
| Kontras ≥ 4,5:1 di mode biasa | ✅ teks biru dan tombol `#2F6FC6`: 4,99:1 di putih, 4,83:1 di `#FBFBFD` (U1). Di atas kaca tergantung latar belakangnya |
| Reduce Motion | Jalur kode diperiksa, hanya fade; alvin untuk cek visual |
| Keyboard penuh dan ring fokus | Shelf, Recall, editor punya pintasan. Kotak OCR di editor tidak bisa dipilih dengan keyboard (U3). Ring fokus: alvin |

### Lingkungan
| Butir | Hasil |
|---|---|
| Multi-monitor, origin negatif | Geometri shelf, Genie, seleksi: test. Layar kedua sungguhan: alvin |
| Campuran Retina/non-Retina | test; alvin |
| Ikon status tersembunyi | Shelf, toast, dan Genie memakai pojok kanan atas layar utama (kode); alvin |
| Light/Dark berganti saat panel terbuka | Warna dinamis (kode); alvin |
