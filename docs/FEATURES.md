# RedactSnap v1.0 — Laporan Fitur

> Status per 2026-12-15 (commit `a8f6873`). Sumber scope: `CLAUDE.md` dan `docs/BLUEPRINT.md`. Laporan ini menjelaskan **apa** yang ada, **di mana** kodenya, dan **bagaimana** sistemnya bekerja.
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
| Anggaran RAM idle | < 50 MB (terakhir 48 MB, Debug, setelah 16 redaksi) |
| Tes otomatis | 96 test, 0 gagal |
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
| 10. Panel menu bar kaca | ◐ |
| 11. Snap Clipboard | ◐ |
| 12. Guide pintasan | ◐ |
| 13. Animasi & aksesibilitas | ◐ |
| 14. Hardening, notarisasi, DMG (H4S3) | ☐ |

---

## 1. Hotkey global & ikon menu bar

**Perilaku.** `⌘⇧X` bekerja dari aplikasi mana pun, tanpa izin Accessibility. Ikon `eye.slash.fill` (template, ikut mode terang/gelap) ada di menu bar. Bila hotkey gagal didaftarkan, baris "⌘⇧X unavailable" muncul di panel. Titik kuning kecil di ikon menandai izin Screen Recording belum diberikan.

**Sistem.** Carbon `RegisterEventHotKey` (nol dependensi). Titik izin adalah subview di tombol status item, bukan digambar ke ikon, agar ikon tetap template. `⌘⇧X` baru saat HUD lama masih tampil akan menutup HUD lama.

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

**Perilaku.** Gambar pratinjau dapat ditarik langsung ke Slack, Chrome (Gmail), Discord, WhatsApp, atau Finder. Saat kursor meninggalkan jendela HUD, HUD menutup sementara dengan efek **Genie** menuju kursor. Drop berhasil → HUD ditutup. Drop gagal atau `Esc` → HUD kembali dan clipboard tidak berubah. Klik biasa (tanpa drag) pada gambar tetap men-toggle kotak. Drag diblokir selama render toggle berlangsung agar gambar lama yang belum disensor tidak terbawa.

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

## 10. Panel menu bar (kaca)

**Perilaku.** Klik ikon menu bar membuka panel kaca selebar 320 pt tepat di bawah ikon (rata kanan, selalu di dalam layar), menggantikan NSMenu biasa. Isi dari atas: Snap Clipboard, garis pemisah, lalu baris menu:

| Baris | Fungsi |
|---|---|
| Redact Area `⌘⇧X` | Memulai seleksi |
| Grant Screen Recording… | Hanya tampil bila izin belum ada |
| Trial: N of 20 left / Licensed ✓ | Status (tidak bisa diklik) |
| Enter License Key… | Hanya tampil bila belum berlisensi |
| Guide `>` | Membuka jendela panduan (bagian 12) |
| About RedactSnap | Panel About standar |
| Quit `⌘Q` | Keluar |

Panel menutup dengan: klik di luar, `Esc`, klik ikon lagi, pindah Space, atau memilih aksi apa pun. Setiap aksi menutup panel lebih dulu agar tidak tertangkap atau menutupi jendela baru. Animasi: fade + slide 8 pt (0,16 dtk) saat buka, fade 0,12 dtk saat tutup; tinggi panel menyesuaikan saat daftar berubah.

**Sistem.** `MenuPanel` adalah `NSPanel` `.nonactivatingPanel` level `.popUpMenu` yang bisa menjadi key window (untuk `⌘Z`/`Esc`) tanpa mengaktifkan app. `MenuPanelController` membuat panel saat dibuka dan **melepas seluruh isinya saat ditutup** (thumbnail tidak tertinggal di RAM); memasang monitor klik global/lokal dan observer pergantian Space. Bila ikon tersembunyi (mis. di balik notch), posisi jatuh ke pojok kanan atas layar utama. Gaya visual: `VisualEffectView` material popover + putih lembut + semburat biru muda; Reduce Transparency → solid.

**Penempatan.** `UI/SnapClipboard/`: `MenuPanel`, `MenuPanelController`, `MenuPanelView`, `MenuPanelBackground`, `MenuRow`, `MenuModel`; pemilik ikon di `UI/MenuBar/StatusItemController.swift`.

**Catatan.** Konsekuensi meninggalkan NSMenu: tidak ada navigasi panah atas/bawah di menu.

---

## 11. Snap Clipboard

*Fitur tambahan yang disetujui user (2026-12-15); pengecualian dari larangan "riwayat" di BLUEPRINT §6.*

**Perilaku.**
- Setiap hasil redaksi masuk daftar (terbaru di atas) berisi thumbnail 64×44, "N redacted" atau "No sensitive data", dan usia ("Just now", "12 min ago"). Maks 30 gambar; daftar menampilkan 4 baris lalu bisa di-scroll.
- **Klik baris** = salin ulang gambar ke clipboard (PNG + TIFF), baris berkedip hijau "Copied to clipboard".
- **Hover baris** = muncul ikon salin dan tombol hapus.
- **Toggle di HUD** memperbarui entri yang sama (gambar dan jumlah redaksi), jadi isi riwayat = isi clipboard.
- **Header:** lencana jumlah, tombol Undo, Redo, dan Hapus Semua (satu langkah undo).
- **Undo/Redo hapus:** `⌘Z` dan `⇧⌘Z` saat panel terbuka; sampai 10 langkah.
- **Auto-delete** (menu di bawah daftar): *Don't keep*, *5 min*, *15 min*, *30 min*, **1 hour (default)**, *On quit*. Pilihan tersimpan di UserDefaults (`snapRetention`). Memilih waktu lebih pendek langsung membuang yang sudah lewat; *Don't keep* menghapus semuanya dan berhenti menyimpan.
- Keadaan kosong menjelaskan cara kerjanya (atau bahwa fitur sedang mati).

**Sistem penyimpanan.**
| Hal | Detail |
|---|---|
| Lokasi | `~/Library/Caches/com.redactsnap.app/SnapClipboard/` (izin folder 0700, file 0600) |
| Format file | `<uuid>.<epoch>.<jumlah>.snap` — metadata di nama file, isi = PNG terenkripsi |
| Enkripsi | AES-256-GCM (CryptoKit bawaan Apple), format nonce + ciphertext + tag; ubahan satu byte menggagalkan dekripsi |
| Kunci | 256-bit acak di Keychain (`kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly`), khusus Mac ini |
| Gagal-aman | Kunci tidak tersedia → tidak menyimpan apa pun. Entri yang tak bisa dibuka dibuang |
| RAM | Hanya metadata; thumbnail dibuat di background (ImageIO) saat panel dibuka dan dilepas saat ditutup |
| Jaringan / log | Tidak ada jaringan; isi gambar tidak pernah di-log |

**Sistem penghapusan.**
1. *Hapus* menandai entri sebagai "sampah" (hilang dari daftar, file masih ada, bisa di-undo).
2. Entri jadi terhapus **sungguhan** bila: jatuh dari tumpukan undo (> 10 langkah), kedaluwarsa, melebihi batas 30 gambar, app quit, atau mode *Don't keep*/*On quit*.
3. Kedaluwarsa diperiksa tiap 30 dtk (timer), saat panel dibuka, saat launch, dan saat pengaturan berubah. Saat launch, riwayat yang masih berlaku dimuat ulang dari disk. Mode *On quit* membersihkan semuanya saat launch dan quit.
4. Penghapusan baru membersihkan tumpukan redo.

**Penempatan.**
| File | Peran |
|---|---|
| `Core/History/SnapHistory.swift` | Logika inti: tambah, update, hapus, undo/redo, kedaluwarsa, salin, thumbnail |
| `Core/History/SnapStore.swift` | Protokol `SnapStoring`, `DiskSnapStore` (terenkripsi), `InMemorySnapStore` (Debug: test/pratinjau) |
| `Core/History/SnapCipher.swift` | Seal/open AES-GCM |
| `Core/History/SnapKeyProvider.swift` | Keychain + penyedia kunci tetap untuk test |
| `Core/History/SnapEntry.swift` | Model + format nama file |
| `Core/History/SnapRetention.swift` | Enum pilihan hapus otomatis |
| `UI/SnapClipboard/SnapClipboardView.swift`, `SnapRowView.swift` | Tampilan daftar, header, menu retensi |
| `Core/Redaction/PasteboardWriter.swift` | `payload(fromPNG:)` untuk salin ulang |
| `Tests/SnapHistoryTests.swift` | 17 test: kedaluwarsa, retensi, undo/redo, batas, enkripsi, gagal-aman |

Folder riwayat di build Debug dengan `RS_DEFAULTS_SUITE` diberi akhiran agar instance uji tidak menyentuh data asli.

---

## 12. Guide pintasan

**Perilaku.** Baris **Guide** (di bawah License) berakhiran `>` sebagai penanda adanya turunan. Hover (±0,12 dtk) atau klik membuka jendela kaca kecil di samping panel (di kanan baris; pindah ke kiri bila tidak muat di layar), sejajar dengan baris Guide. Hover menutup sendiri ±0,25 dtk setelah kursor meninggalkan baris dan jendela panduan. **Klik mengunci** jendela tetap terbuka; klik lagi menutupnya. Isi:

| Tombol | Fungsi |
|---|---|
| `⌘ ⇧ X` | Pilih area dan blur data sensitif |
| `Esc` | Batalkan seleksi (klik kanan juga bisa) |
| `Click` | Kotak di pratinjau: blur/unblur |
| `Drag` | Pratinjau ke aplikasi mana pun |
| `⌘ V` | Tempel gambar hasil redaksi |
| `⌘ Z` | Undo hapus di Snap Clipboard |
| `⇧ ⌘ Z` | Redo |

**Sistem.** Jendela kedua berupa `MenuPanel` terpisah. `MenuPanelController` mengelola status hover baris, hover jendela, dan kunci, dengan debounce agar tidak berkedip. Posisi vertikal dihitung dari frame baris Guide (dilaporkan SwiftUI lewat preference key) lalu dijepit ke area layar yang terlihat.

**Penempatan.** `UI/SnapClipboard/GuideView.swift` (isi + keycap), `MenuPanelController.swift` (logika hover/kunci/posisi), `MenuPanelView.swift` (baris Guide).

---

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
| `RS_PREVIEW` | `permission`, `permission-waiting`, `permission-restart`, `license`, `license-error`, `license-activated`, `menu-trial` (membuka panel dengan gambar contoh sintetis; `RS_PREVIEW_EMPTY`, `RS_PREVIEW_GUIDE` untuk varian) |
| `RS_APPEARANCE` | `light` / `dark` |
| `RS_SLOW_MOTION` | Perlambat animasi N× |
| `RS_REDUCE_MOTION`, `RS_REDUCE_TRANSPARENCY` | Paksa mode aksesibilitas |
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

- **96 test otomatis** (tanpa jaringan nyata kecuali satu test offline ke `127.0.0.1:1`): pola sensitif (≥ 5 positif + ≥ 3 negatif per kategori), koordinat, blur, pasteboard, geometri capture/seleksi/HUD/Genie, model HUD, drag-out, trial, parsing respons Polar, model lisensi, model izin, Snap Clipboard.
- **Terverifikasi otomatis di app nyata:** ketikan tetap masuk saat HUD tampil; toggle dan restore clipboard identik; drag berhasil/gagal/`Esc`; 12 dari 12 drop diterima; auto-dismiss ±8,7 dtk; aktivasi Polar sandbox; panel menu bar (buka, hapus, undo/redo, salin ulang, retensi, hover/kunci Guide, tutup saat klik di luar/`Esc`).
- **RAM idle** (`footprint`, setelah ≥ 10 redaksi): 40 MB sebelum panel baru; **48 MB** setelah panel baru + 16 redaksi (Debug; margin tipis, belum diukur di Release).

## 17. Hal yang belum dikerjakan / diverifikasi

| Item | Keterangan |
|---|---|
| H3S2 (cek user) | Mengetik di TextEdit saat HUD tampil, pindah Space |
| H4S1 (cek user) | Drag ke Slack/Gmail/Discord/WhatsApp/Finder; `nettop`/LuLu |
| Persetujuan visual H4S2 | Termasuk panel baru, Snap Clipboard, Guide |
| Lisensi produksi | Org ID Polar + URL checkout produksi |
| Uji tertunda | Multi-monitor, layar non-Retina, VM macOS 13 (fallback `SCStream`), Reduce Motion secara visual, HUD gagal OCR, drag ke app pihak ketiga, pengaturan "On quit" saat quit sungguhan, panel di layar kedua |
| **H4S3** | Audit RAM/leak (Instruments 5 menit), uji slice Intel (Rosetta), AppIcon final, sign → notarize → staple → DMG, `BACKLOG.md`, tag `v1.0.0`. Butuh: nama sertifikat Developer ID, profil keychain notarytool, dan nilai Polar produksi |

## 18. Struktur direktori

```
App/                 Entry point, AppDelegate, hotkey, state, defaults, preview Debug
Core/Capture/        Izin, seleksi area, ScreenCaptureKit
Core/Redaction/      OCR, pola sensitif, blur, pipeline, pasteboard
Core/History/        Snap Clipboard: riwayat, penyimpanan terenkripsi, kunci Keychain
Licensing/           Trial, lisensi Polar, jendela lisensi (satu-satunya kode jaringan)
UI/MenuBar/          Status item
UI/SnapClipboard/    Panel menu bar kaca, daftar riwayat, Guide
UI/HUD/              Quick-HUD, drag-out, animasi terbang & Genie
UI/Permission/       Modal izin Screen Recording
UI/Shared/           Palet, motion, komponen kaca bersama
Resources/           Assets.xcassets (AppIcon placeholder, AccentColor)
Tests/               96 unit test
docs/                BLUEPRINT.md, FEATURES.md (file ini)
.claude/skills/      Panduan teknis per area
project.yml          Spesifikasi XcodeGen
```
