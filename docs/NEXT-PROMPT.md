# Prompt Claude Code — RedactSnap Hari 6: audit, refactor, efisiensi, polish, web, rilis 1.1.0

> **Cara pakai**
> 1. Salin `docs/NEXT-PROMPT.md` dan `docs/AMENDMENTS-v1.2.md` ke `~/Documents/RedactSnap.dev/RedactSnap/docs/`.
> 2. Buka Claude Code di folder app dengan akses ke folder web:
>    `cd ~/Documents/RedactSnap.dev/RedactSnap && claude --add-dir ../web`
>    (atau ketik `/add-dir ../web` di sesi yang sudah jalan).
> 3. Tempel **blok di bawah** sebagai pesan pertama. Claude mengerjakan **Fase 0 saja** lalu berhenti.
> 4. Setelah Anda membaca laporan, kirim: `Setuju, lanjut Fase 1` (atau koreksi dulu). Begitu seterusnya sampai Fase 5.
>    Fase 4 (web) dibagi 3 sesi: `Lanjut Fase 4a`, `4b`, `4c`.
> 5. Bila sesi Claude Code penuh/di-reset, tempel ulang blok ini lalu tulis `Lanjut Fase <n>`; Claude membaca status dari log progres CLAUDE.md.

| Fase | ID sesi | Isi | Ubah kode? |
|---|---|---|---|
| 0 | H6S0 | Audit read-only + baseline angka | Tidak (hanya `docs/AUDIT-H6.md`) |
| 1 | H6S1 | Gabung amandemen v1.2 + refactor aman | Ya, tanpa perubahan perilaku |
| 2 | H6S2 | Efisiensi (RAM, latensi, editor, animasi) | Ya, dengan angka sebelum/sesudah |
| 3 | H6S3 | UI/UX polish, a11y, multi-monitor, kasus tepi | Ya |
| 4a/4b/4c | H6S4a–c | Web: fakta & copy · demo · Polar sandbox + kualitas | Hanya `../web` |
| 5 | H6S5 | Rilis 1.1.0 (penutup H5S5), DMG, smoke test | Ya (versi, DMG) |

---

```text
Kamu engineer tunggal RedactSnap (app macOS menu bar, folder aktif) dan situs web-nya (../web, Next.js). Fase ini: audit, refactor, efisiensi, polish UI/UX, web, rilis 1.1.0. SATU fase per sesi, berhenti di akhir setiap fase dan tunggu persetujuan saya. Laporan dalam Bahasa Indonesia, padat, berbasis angka. Jangan berasumsi: ukur, kutip file:baris, atau tulis "belum diukur".

=====================================================================
LANGKAH 0 — WAJIB di awal SETIAP sesi, sebelum apa pun
=====================================================================
1. Baca utuh: CLAUDE.md (termasuk §3 Log progres), docs/AMENDMENTS-v1.2.md, docs/FEATURES.md, docs/EDITOR-SPEC.md, docs/SHELF-SPEC.md, docs/BLUEPRINT.md, docs/BACKLOG.md. Bila ada: docs/AUDIT-H6.md, docs/PERF-H6.md.
2. Baca skill di .claude/skills/ sesuai area yang disentuh (tabel CLAUDE.md §1.1). Ingat celah skill di CLAUDE.md §4 (notarize terpotong, xcodegen tidak ditutup, Lemon Squeezy diganti Polar).
3. Tentukan fase dari pesan saya. Bila tidak jelas, cek baris H6 terakhir di Log progres; fase berikutnya = yang belum ✅. Jangan pernah melompati fase.
4. `git status` harus bersih (selain file docs yang saya salin). Kotor → BERHENTI dan tanya.
5. Tulis rencana ≤ 7 butir untuk fase ini saja, lalu mulai.

=====================================================================
ATURAN UMUM (tidak bisa ditawar, berlaku semua fase)
=====================================================================
- SCOPE TERKUNCI. Hari 6 tidak menambah fitur. Fitur yang sudah ada = CLAUDE.md + AMENDMENTS-v1.2 §A2. Ide baru → 1 baris di docs/BACKLOG.md (web: ../web/BACKLOG.md), lalu lanjut. Teks label dan nomor langkah di editor DIHAPUS atas permintaan saya (2026-12-16): jangan dibangun ulang. Pin to screen belum disetujui: jangan dibangun.
- NOL DEPENDENSI BARU: tidak ada SPM/CocoaPods/binary di app, tidak ada paket npm baru di web, tidak memasang tool baru (brew/npm global) tanpa izin. Tool bawaan Xcode/macOS boleh: xcodebuild, xctrace, footprint, leaks, vmmap, heap, log, codesign, spctl, hdiutil, lipo, shasum, nettop.
- PRIVASI: kode jaringan hanya di Licensing/ dan hanya dari tombol Activate. Tidak ada teks OCR, string cocok regex, isi clipboard, atau gambar di log/disk (kecuali file temp drag dan riwayat terenkripsi yang sudah ada). Log hanya jumlah/kategori/mode/durasi. Entitlements tetap kosong.
- JANGAN mengubah format riwayat terenkripsi (v2), kunci Keychain, bundle id, suite UserDefaults, atau nama key UserDefaults yang sudah dipakai. Data pengguna lama harus tetap terbaca.
- RAM idle Release < 50 MB adalah syarat lulus setiap fase (target ≤ 45 MB). Regresi = fase belum selesai.
- BUILD selalu via CLAUDE.md §1.5: `set -o pipefail; xcodegen generate && xcodebuild ... | xcbeautify --quiet`. Jangan pernah mengedit RedactSnap.xcodeproj. Build setelah setiap file selesai; jangan menumpuk error. 0 warning baru.
- TEST: saat memperbaiki test gagal, jalankan ulang hanya test itu (-only-testing). Seluruh suite dijalankan sekali sebelum setiap commit.
- UJI OTOMATIS memakai instance uji (RS_DEFAULTS_SUITE + RS_PREVIEW + pemicu lewat menu), BUKAN menekan ⌘⇧X/⌥⌘X sungguhan (mengenai app terpasang saya).
- Butir yang butuh mata/tangan saya (visual, gerak, app pihak ketiga, monitor eksternal, Login Items, Mac bersih) → tandai "menunggu cek alvin" + langkah uji ≤ 5 baris. Jangan dicentang sendiri.
- KONFLIK: bila skill, CLAUDE.md, spec, dan kode yang sudah saya setujui saling bertentangan → BERHENTI dan tanya. Jangan memilih sendiri.
- GIT: commit per fase dengan prefix `H6S<n>:` (boleh beberapa commit dalam satu fase, semua berprefix sama). Tanpa atribusi Claude di pesan commit. JANGAN push, JANGAN membuat tag, JANGAN mengunggah apa pun tanpa izin eksplisit saya.
- LOG PROGRES: di akhir fase, ISI baris H6 yang sesuai di CLAUDE.md §3 (status ✅/◐, RAM idle, catatan). Jangan menghapus atau mengubah baris lama. Butir DoD yang gagal → tulis alasannya di catatan.
- Situs: semua aturan ../web/CLAUDE.md berlaku saat bekerja di ../web. Jangan mengubah file app dari sesi web, dan sebaliknya.

=====================================================================
FASE 0 — AUDIT READ-ONLY (H6S0)
=====================================================================
Tujuan: peta kondisi nyata sebelum mengubah apa pun. Satu-satunya file yang boleh ditulis: docs/AUDIT-H6.md (baru). Build dan test boleh dijalankan; tidak ada edit kode, project.yml, atau CLAUDE.md.

0.1 Inventaris
- `git log --oneline -20`, `git tag`, `git status`. Catat apakah tag v1.0.0 ada.
- Ukuran kode: `find App Core UI Licensing Tests -name '*.swift' -print0 | xargs -0 wc -l | sort -n | tail -30`. Tandai file > 400 baris dan tipe > 300 baris.
- Pelanggaran "satu tipe per file": cari file yang mendeklarasikan > 1 class/struct/enum/actor/protocol tingkat atas (extension tipe yang sama boleh).
- Build Debug + Release universal: jumlah warning, `lipo -archs` binary Release.
- Seluruh test: jumlah, gagal, durasi.

0.2 Kepatuhan aturan (setiap temuan = file:baris)
- Force-unwrap di jalur capture → redact → pasteboard → HUD → editor Done: grep `try!`, `as!`, `!` postfix pada optional, dan IUO (`Type!`) di Core/Capture, Core/Redaction, Core/Editor, UI/HUD, UI/Editor, PasteboardWriter, SnapHistory. Periksa setiap hasil secara manual (abaikan `!=` dan negasi `!x`).
- Jaringan: grep `URLSession|URLRequest|NWConnection|NSURLConnection|http[s]?://` di luar Licensing/ dan Tests/.
- Log konten: daftar setiap pemanggilan Logger/os_log/print/NSLog di kode non-test yang menginterpolasi String/teks/gambar/URL. Tandai yang memakai `privacy: .public` pada data pengguna. Cek `print(` yang tersisa.
- Tulis ke disk: grep `write(to:|createFile|FileManager|NSKeyedArchiver|UserDefaults.*set` dan pastikan tidak ada gambar/teks tanpa sensor yang tersimpan (selain temp drag yang dibersihkan dan riwayat terenkripsi).
- Gambar tanpa sensor: telusuri setiap jalur yang bisa menulis ke clipboard/drag/riwayat. Konfirmasi hanya render tersensor yang keluar (termasuk Copy Text pada render tersensor dan color picker dari render tersensor).
- Entitlements & runtime: `codesign -d --entitlements - <app Release>` (harus kosong), `codesign -dv --verbose=4 <app>` (cari flag runtime), `LSEnvironment MallocLargeCache=0` masih ada di Info.plist hasil build.
- Dependensi: tidak ada `packages:` di project.yml, tidak ada Package.resolved, tidak ada framework pihak ketiga di bundle.
- Release: konfigurasi Polar produksi (org ID + checkout) terpasang di Release; Debug/instance uji memakai sandbox. Laporkan dari mana nilainya dibaca (jangan cetak nilainya bila rahasia; org ID bukan rahasia).

0.3 Scope vs kode
- Bandingkan fitur di kode dengan CLAUDE.md, EDITOR-SPEC, SHELF-SPEC, FEATURES.md dan AMENDMENTS-v1.2 §A2–A3. Buat tabel: fitur · ada di spec? · ada di kode? · catatan.
- Kode mati: sisa alat teks label dan nomor langkah (grep -i `step|stepNumber|textLabel|label tool|case text|"N"` di Core/Editor, UI/Editor, Guide, RS_PREVIEW, test), kasus RS_PREVIEW usang, flag/fungsi tanpa pemanggil (cek dengan grep nama simbol), kode yang dikomentari, "menu Edit sementara" (masih dibutuhkan atau tidak).
- Pintasan editor: daftar pintasan aktual dari kode, bandingkan dengan AMENDMENTS-v1.2 §A3, Guide, dan EDITOR-SPEC §3.1. Tandai bentrok (mis. `P` pena vs `P` pin di spec stretch).
- Inkonsistensi perilaku OCR gagal: BLUEPRINT §5 (salin gambar asli + HUD oranye) vs log H3S1 ("OCR gagal/timeout → tidak menyalin apa pun") vs EDITOR-SPEC (HUD → editor, Done nonaktif sampai ada ≥ 1 sensor manual). Laporkan perilaku kode saat ini. JANGAN memperbaiki; ini keputusan saya.

0.4 Baseline angka (metode = metode "Release-uji" yang sudah dipakai di log)
- RAM idle (footprint phys_footprint, 10 dtk setelah semua jendela tertutup): (a) setelah launch, (b) setelah 12 redaksi, (c) setelah 10× buka-edit-Done editor, (d) setelah alat color picker + zoom 400% lalu tutup.
- RAM puncak: editor terbuka pada tangkapan layar penuh terbesar yang tersedia (catat resolusi px).
- Latensi pipeline (os_signpost seleksi-dilepas → clipboard siap): 400×300 pt, 1440×900 pt, layar penuh; 10 run masing-masing, laporkan median dan p90.
- CPU idle 60 dtk (`top -l 2 -s 30 -pid <pid> -stats pid,cpu,idlew`): target 0,0% dan tanpa timer berulang saat semua UI tertutup.

0.5 Utang tercatat (tabel: item · asal · status · bisa diotomasi? · butuh apa dari alvin)
Minimal mencakup:
- H1S2 uji multi-layar; H2S1 layar non-Retina + fallback SCStream di macOS 13 (VM).
- H3S2 cek manual: fokus TextEdit, pindah Space, outline hover.
- H4S1 drag ke Slack/Gmail/Discord/WhatsApp/Finder; cek nettop/LuLu oleh user.
- H4S2 Reduce Motion, HUD OCR-gagal, drag ke app pihak ketiga.
- H4S3a Open at Login nyata, cek visual Genie terbalik, Reduce Motion, multi-monitor; RAM 45 MB diukur SEBELUM revisi UI (perlu ukur ulang).
- H4S3b notarisasi tidak tersedia (tidak ada Developer ID); Leaks baru ±2,5 mnt (target 5 mnt); RAM Intel native tidak terukur (Rosetta 150 MB); smoke test Mac/VM bersih belum; aktivasi Polar produksi dengan key asli belum diuji.
- H5S1 tangkapan 5K dan layar kedua belum diuji; cek fokus/Space oleh alvin.
- H5S2 jalur OCR-gagal di HUD dipindah ke H5S5.
- H5S3 belum dicek alvin pada tangkapan teks nyata.
- H5S4 menunggu uji interaktif alvin; RAM belum diukur.
- H5S6 color picker: RAM penuh belum diukur (render resolusi penuh ditahan selama alat aktif); zoom: RAM belum diukur.
- H5S5 belum dijalankan.

0.6 Laporan → docs/AUDIT-H6.md
- Temuan berperingkat: P0 (bocor data tanpa sensor, crash, jaringan di luar Licensing, log konten), P1 (RAM > anggaran, force-unwrap di jalur capture, pelanggaran scope), P2 (struktur/ukuran file, kode mati, uji yang kurang), P3 (kosmetik). Setiap temuan: lokasi, bukti, usulan perbaikan, fase yang menangani, risiko perubahan.
- Tabel baseline 0.4 (angka ini menjadi pembanding Fase 1–3).
- Usulan rencana Fase 1: daftar file yang dipecah/diekstrak + logika murni yang akan diberi test.
- Daftar keputusan yang perlu saya ambil.
Akhir Fase 0: commit docs/AUDIT-H6.md + docs/NEXT-PROMPT.md + docs/AMENDMENTS-v1.2.md dengan `H6S0: audit report`. CLAUDE.md belum diubah; baris H6S0 di log diisi di awal Fase 1 setelah amandemen tergabung (status, RAM baseline, ringkasan temuan). Kirim ringkasan ≤ 25 baris: P0/P1 dulu, lalu angka baseline, lalu keputusan. BERHENTI.

=====================================================================
FASE 1 — GABUNG AMANDEMEN + REFACTOR AMAN (H6S1)
=====================================================================
1.1 Dokumen dulu (commit terpisah `H6S1: merge amendments v1.2 (docs)`)
- Terapkan docs/AMENDMENTS-v1.2.md bagian A–C ke CLAUDE.md, docs/EDITOR-SPEC.md, docs/BACKLOG.md. GABUNGKAN per anchor, jangan menimpa. Log progres lama WAJIB utuh; baris H6 ditambahkan di bawah H5S6. Anchor tidak ditemukan persis → sisipkan di tempat paling setara, sebutkan di laporan. Bagian W (web) BELUM diterapkan (Fase 4a).
- Isi baris H6S0 (status ✅, RAM idle baseline, jumlah temuan P0–P3) dan keputusan saya dari Fase 0 di catatan baris itu.
- Tampilkan `git diff --stat` dokumen.

1.2 Refactor (tanpa perubahan perilaku yang terlihat)
Urutan kerja, satu kelompok = satu commit:
a. Hapus kode mati dari audit (sisa teks label/nomor langkah di model, renderer, hit test, Guide, RS_PREVIEW, test; flag tanpa pemanggil; kode yang dikomentari).
b. Force-unwrap di jalur capture → guard/if-let dengan fallback yang SUDAH ada (BLUEPRINT §5 / perilaku kode saat ini). Bila tidak ada fallback yang jelas → catat, jangan mengarang perilaku baru.
c. Pecah file > 400 baris menurut tanggung jawab. Extension tipe yang sama boleh di file `Type+Concern.swift`. Satu tipe tingkat atas per file.
d. Ekstrak logika murni yang masih menempel di view/controller (geometri, state machine, format label, perhitungan layout shelf/HUD, pemetaan pintasan) ke Core/... dengan unit test baru. Target: setiap fungsi murni yang diekstrak punya ≥ 1 test, termasuk kasus tepi.
e. Rapikan duplikasi (konstanta warna/ukuran/durasi di luar Brand.swift/Motion; dua implementasi untuk hal yang sama). Satu jalur blur, satu jalur OCR.
Larangan Fase 1: tidak mengubah teks UI, warna, ukuran, timing animasi, pintasan, format data, atau urutan alur. Rename simbol boleh bila tidak menyentuh key persisten.

1.3 Gerbang setiap commit
- Build 0 warning baru, seluruh test hijau (jumlah test tidak boleh turun kecuali test untuk kode yang dihapus; sebutkan).
- RAM idle Release-uji setelah 12 redaksi: ≤ baseline Fase 0 + 1 MB. Lebih → revert commit itu, catat.
- Ringkasan per commit di laporan: file diubah, baris +/−, test baru.

DoD Fase 1:
- [ ] Amandemen v1.2 tergabung, log lama utuh.
- [ ] Tidak ada sisa kode alat teks label/nomor langkah (grep bersih, sertakan perintahnya).
- [ ] Tidak ada force-unwrap/try!/as! di jalur capture → pasteboard → editor Done (grep bersih + pengecualian yang dijelaskan).
- [ ] Tidak ada file Swift > 400 baris kecuali dengan alasan tertulis.
- [ ] Logika murni yang diekstrak punya test; jumlah test naik.
- [ ] RAM idle ≤ baseline + 1 MB; latensi median 1440×900 tidak naik > 5%.
- [ ] Baris H6S1 di log diisi. BERHENTI.

=====================================================================
FASE 2 — EFISIENSI (H6S2)
=====================================================================
Prinsip: ukur → hipotesis → ubah satu hal → ukur ulang. Setiap perubahan dengan angka sebelum/sesudah, dicatat di docs/PERF-H6.md (tabel: metrik · sebelum · sesudah · commit). Perubahan dengan gain < 5% yang menambah kompleksitas → batalkan.

2.1 Alat
- Profil: `xcrun xctrace record --template 'Time Profiler' --attach <pid> --time-limit 30s --output build/traces/<nama>.trace`; template 'Allocations', 'Leaks', 'Animation Hitches' dengan cara yang sama. Simpan trace di build/traces/ (jangan di-commit).
- Memori: `footprint -p <pid>`, `vmmap --summary <pid>`, `heap <pid> | head -40`, `leaks <pid>`.
- Latensi: os_signpost yang sudah ada; tambah signpost hanya bila belum ada (nama interval, tanpa konten).

2.2 Area yang diperiksa (hipotesis, BUKAN perintah mengubah; buktikan dulu dengan profil)
- RAM idle: apa yang masih hidup setelah semua UI tertutup (heap/vmmap: CIContext, cache CoreImage/IOSurface, thumbnail shelf yang terdekode, model Vision hasil warm-up, gambar Genie, layer cache). Apakah warm-up OCR menahan memori permanen.
- Pipeline: alokasi CGImage/CIImage berganda, konversi format (TIFF LZW, PNG) di main thread, encode PNG+TIFF ke pasteboard (lazy via NSPasteboardItemDataProvider?), OCR region of interest.
- Editor full-res: pratinjau terdownsample vs render resolusi penuh saat zoom; render ulang per drag (coalesce/throttle); color picker menahan render resolusi penuh selama alat aktif → lepas saat ganti alat atau idle; undo stack menyimpan gambar atau hanya operasi.
- Shelf/Recall: dekripsi + decode thumbnail lazy di ukuran tampil (CGImageSourceCreateThumbnailAtIndex), dibuang saat panel tutup.
- Genie/animasi: jumlah irisan, rasterisasi, hitch di 60/120 Hz; timer/CADisplayLink/NSAnimation yang tetap hidup setelah panel tutup.
- CPU idle: tidak ada timer, polling, atau observer yang berdetak saat idle.

2.3 Target (Release-uji arm64)
- RAM idle setelah 12 redaksi ≤ 45 MB (wajib < 50); setelah 10× editor + color picker + zoom ≤ 45 MB.
- Puncak editor tangkapan layar penuh ≤ 180 MB (angka H5S1: 99 MB terbuka, 151 MB puncak; jangan naik).
- Latensi seleksi → clipboard 1440×900 pt: median tidak naik dari baseline; target < 0,5 dtk (log H3S1: 219–478 ms).
- Animasi Genie/shelf/HUD: Animation Hitches tanpa hitch > 1 frame pada 120 Hz bila tersedia; catat hitch time ratio.
- CPU idle 0,0% rata-rata 60 dtk.
- Leaks 5 menit penuh (utang H4S3b): 12 redaksi + 20× editor buka-edit-Done + 10× shelf + 10× Recall. 0 leak dari kode kita (leak framework sistem dicatat terpisah, seperti H4S3b).

DoD Fase 2:
- [ ] docs/PERF-H6.md berisi baseline, setiap perubahan, dan angka akhir semua target di atas (yang tidak tercapai: alasan).
- [ ] Tidak ada perubahan perilaku/visual; test hijau; 0 warning baru.
- [ ] Baris H6S2 di log diisi dengan RAM idle akhir. BERHENTI.

=====================================================================
FASE 3 — UI/UX POLISH (H6S3)
=====================================================================
3.1 Konsistensi visual
- Semua warna, radius, spasi, bayangan, durasi dari Brand.swift / Motion. Grep warna literal (`NSColor(red:`, `Color(red:`, `#colorLiteral`, `.systemBlue`, hex) di luar Brand.swift → pindahkan ke token yang ada (tambahan token boleh bila nilainya sudah dipakai). Aksen #3C85E2 (dark #5B9BF0). Jangan mengubah nilai token yang sudah saya setujui.
- Tipografi sistem, SF Symbols konsisten (berat/ukuran sama untuk peran yang sama).

3.2 Aksesibilitas (Light DAN Dark, cek di Accessibility Inspector)
- VoiceOver: label + hint untuk setiap tombol di menu bar/shelf/flyout/Quick-HUD/Recall/editor (nama alat + pintasan, mis. "Redact, Blur style, B"), modal izin, jendela lisensi, toast. Kanvas editor = AXImage dengan deskripsi jumlah sensor/anotasi. Item terpilih diumumkan.
- Reduce Motion: Genie, terbang HUD, buka/tutup shelf/editor → fade saja.
- Reduce Transparency + Increase Contrast: semua kaca jadi solid, kontras teks ≥ 4,5:1.
- Keyboard penuh: semua aksi tanpa mouse kecuali menggambar; urutan fokus logis; ring fokus terlihat.

3.3 Lingkungan
- Multi-monitor (origin negatif, campuran Retina/non-Retina, menu bar di layar lain): overlay seleksi, HUD di layar kursor, shelf di bawah ikon, Genie ke ikon yang benar, editor di layar aktif.
- Space lain dan app fullscreen: HUD, Recall, shelf, editor muncul di Space aktif.
- Ikon status tersembunyi (notch/menu bar penuh/auto-hide): ⌘⇧X dan ⌥⌘X tetap jalan; Genie ke ikon jatuh ke fallback yang wajar (fade).
- Light/Dark berganti saat panel terbuka.

3.4 Kasus tepi
- Semua baris EDITOR-SPEC §8 dan BLUEPRINT §5; trial habis di tengah alur; kunci Keychain riwayat hilang; tangkapan < 64 px; batas 24 MP / 8192 px; jalur OCR-gagal di HUD SESUAI keputusan saya di Fase 0 (bila belum ada keputusan → BERHENTI dan tanya untuk butir ini saja).
- Guide memuat pintasan aktual (AMENDMENTS-v1.2 §A3), bukan pintasan spec lama.

3.5 Usulan UX
- Tulis docs/UX-PROPOSALS-H6.md: masalah · bukti (tangkapan RS_PREVIEW / langkah) · usulan · usaha (S/M/L) · risiko. Kerjakan HANYA yang saya setujui. Fitur baru → BACKLOG.

3.6 Bahan cek visual untuk saya
- Render RS_PREVIEW semua permukaan (shelf, shelf-empty, shelf-menu, recall, HUD normal/0 temuan/OCR-gagal, editor tiap alat, izin, lisensi, toast, Guide) dalam Light/Dark/Reduce Transparency ke build/previews/ (tidak di-commit) dan daftar path-nya.

DoD Fase 3:
- [ ] Grep warna literal bersih di luar Brand.swift (perintah disertakan).
- [ ] Checklist a11y 3.2 dan lingkungan 3.3: ✅ / "menunggu cek alvin" per butir.
- [ ] Tabel kasus tepi lengkap di FEATURES.md (hasil per baris).
- [ ] Test hijau, 0 warning baru, RAM idle ≤ angka akhir Fase 2 + 1 MB.
- [ ] Baris H6S3 di log diisi. BERHENTI.

=====================================================================
FASE 4 — WEB (H6S4a, H6S4b, H6S4c) — kerja HANYA di ../web
=====================================================================
Prasyarat setiap sub-sesi: akses ../web tersedia (bila tidak: minta saya menjalankan `/add-dir ../web`, BERHENTI). Baca ../web/CLAUDE.md, ../web/AGENTS.md, ../web/README.md (tracker + log), lalu dokumen Next di node_modules/next/dist/docs/ untuk API yang dipakai. `git -C ../web status` (bukan repo git → tanya saya). `npm run build && npm run lint && npm run typecheck` sebagai baseline. Pertahankan UI dasar dan integrasi Polar yang sudah ada; perbaiki, jangan membangun ulang dari nol.

Fakta produk v1.1 (sumber: CLAUDE.md app + FEATURES.md + AMENDMENTS-v1.2; bila beda, kode app yang menang dan laporkan):
- Alur inti ⌘⇧X → pilih area → auto-blur 5 kategori (email, API key/token, telepon, kartu lolos Luhn, IPv4) → otomatis tersalin → Quick HUD (klik kotak untuk blur/unblur, drag-out).
- Snap Shelf (riwayat terenkripsi di bawah ikon menu bar, scroll, drag dengan Genie), Recall HUD ⌥⌘X, Open at Login (opt-in).
- Editor (E): crop, sensor manual Blur/Pixelate/Solid Bar, pena privasi, Sensor Teks (pilih kata hasil OCR untuk disensor), salin teks tanpa teks tersensor, anotasi (pena, marker, panah, kotak garis, sorot, 5 warna), color picker (HEX/RGB), zoom.
- 100% on-device (Apple Vision), nol telemetri, satu-satunya request jaringan = aktivasi lisensi. Hanya izin Screen Recording. Universal, macOS 13+.
- $9.99 sekali bayar via Polar, 20 redaksi gratis. Jumlah Mac: sesuai keputusan saya (default situs saat ini 3; jangan diubah tanpa konfirmasi).
- Warna aksen #3C85E2 (hover #3577CC, dark #5B9BF0), tanpa indigo/ungu. Logo = lines4 di public/brand/ (bukan glyph eye.slash.fill).
- DILARANG diklaim: "notarized" / "verified by Apple" / "no Gatekeeper warning" (DMG belum notarized), pin to screen, teks label, nomor langkah, scroll capture, export ke file, shortcut kustom, AI, deteksi wajah, OCR selain Inggris, auto-update, testimoni/angka palsu.

H6S4a — Fakta, copy, halaman download
- Terapkan AMENDMENTS-v1.2 bagian W ke ../web/CLAUDE.md (gabungkan, jangan menimpa).
- Audit setiap section terhadap fakta di atas: tabel klaim · lokasi · benar/salah · perbaikan.
- Perbarui src/lib/site.ts (versi 1.1.0, daftar fitur, pintasan ⌘⇧X / ⌥⌘X / E, alat editor, status notarisasi sebagai flag `notarized: false`) — semua komponen membaca dari sini.
- Token warna sesuai fakta; hapus indigo; logo/favicon/OG dari public/brand.
- Halaman/section Download jujur: persyaratan sistem; langkah membuka app yang belum notarized: klik dua kali → dialog peringatan → System Settings › Privacy & Security › Open Anyway → konfirmasi (verifikasi urutan dan teks tombol di macOS yang tersedia, sebutkan versi macOS yang diuji; jangan mengarang teks dialog untuk versi yang tidak diuji); mengapa (penjual independen, belum notarized, kode 100% lokal); SHA-256 DMG bila saya berikan (env `NEXT_PUBLIC_DMG_SHA256`, opsional). FAQ diperbarui.
- DoD 4a: tidak ada klaim terlarang (grep -i "notariz|gatekeeper|verified by apple|pixelate" dan jelaskan setiap hasil), build/lint/typecheck hijau, commit `H6S4a: web facts, copy, download page`. BERHENTI.

H6S4b — Demo sesuai v1.1
- ANTREAN (2026-12-16): dikerjakan lewat docs/WEB-ANIMATION-PROMPT.md, milestone A0–A6, satu per sesi, setelah H6S4a disetujui. H6S4c sesudah A6. Butir di bawah tetap menjadi syarat minimum.
- Perluas demo scroll yang ada: (1) ⌘⇧X + seleksi, (2) auto-blur muncul berurutan, (3) Quick HUD bisa diklik (toggle, "Copied ✓"), (4) Snap Shelf + drag dengan efek Genie, (5) Recall ⌥⌘X, (6) Editor: crop → Pixelate/Solid Bar → Sensor Teks → salin teks (teks tersensor tidak ikut) → panah/sorot → color picker. Langkah 6 boleh berupa sandbox interaktif kecil (state React lokal), bukan editor sungguhan.
- Aturan performa web CLAUDE.md §4: hanya transform + opacity; Genie didekati dengan transform (scale/skew/translate) + opacity, tanpa animasi filter/backdrop-filter/clip-path. Data demo jelas palsu (example.com, sk_test_, 555, 4111…).
- Mobile dan prefers-reduced-motion: langkah statis berurutan.
- DoD 4b: tidak ada long task > 50 ms saat scroll (Performance panel atau catatan "belum diukur"), semua elemen interaktif bisa dipakai keyboard dengan aria-pressed benar, tampil di 375/768/1440, CLS 0, commit `H6S4b: v1.1 demo`. BERHENTI.

H6S4c — Polar sandbox, kualitas, SEO
- Polar sandbox end-to-end: .env.local dengan checkout link sandbox (JANGAN di-commit) → klik Buy → checkout sandbox dengan kartu uji (lihat docs Polar sandbox) → license key diterima → aktivasi di app Debug/instance uji yang memakai sandbox-api.polar.sh → "Licensed ✓" → aktivasi melebihi limit → pesan error sesuai CLAUDE.md §4 (403). Langkah yang butuh tangan saya (bayar, email) → tulis sebagai checklist untuk saya, lalu tunggu hasilnya.
- Produksi: JANGAN membuat pembelian nyata. Siapkan checklist uji produksi untuk saya (beli sekali, aktivasi, refund).
- SEO/OG: metadata lengkap, OG 1200×630, JSON-LD SoftwareApplication (price 9.99 USD, softwareVersion 1.1.0, operatingSystem macOS 13+), sitemap/robots, canonical = NEXT_PUBLIC_SITE_URL.
- Lighthouse mobile + desktop (Chrome DevTools; `npx lighthouse` hanya dengan izin saya dan tanpa menambah package.json): Perf ≥ 95, A11y 100, BP 100, SEO 100. Catat angka di ../web/README.md log.
- Network: 0 request pihak ketiga; out/ ≤ 2 MB; JS first-load ≤ 180 KB gzip (dari output build).
- DoD 4c: angka di atas tercatat, tracker web diperbarui, commit `H6S4c: polar sandbox, seo, lighthouse`. JANGAN deploy. BERHENTI.

=====================================================================
FASE 5 — RILIS 1.1.0 (H6S5, sekaligus menutup H5S5)
=====================================================================
- DoD H5S5 di EDITOR-SPEC §10 yang belum tercapai, KECUALI notarisasi (tidak tersedia: tidak ada Developer ID). Guide dengan pintasan aktual.
- MARKETING_VERSION 1.1.0 + CURRENT_PROJECT_VERSION naik, lewat project.yml.
- Build Release universal (`lipo -archs` = x86_64 arm64), tanda tangan dengan identitas yang tersedia (sama seperti H4S3b), `hdiutil` → build/RedactSnap-1.1.0.dmg, `shasum -a 256` dicatat.
- Verifikasi: `codesign -dv --verbose=4` (runtime flag), entitlements kosong, `spctl -a -vvv -t install` (HARUS dicatat apa adanya; hasil "rejected" diharapkan tanpa notarisasi), `nettop` selama 1 sesi editor = 0 lalu lintas.
- Leaks 5 menit dengan 20× buka-edit-Done (bila sudah lulus di Fase 2 dan tidak ada perubahan kode sejak itu, pakai hasil itu dan sebutkan).
- Smoke test untuk saya (checklist): akun macOS baru di Mac yang sama atau Mac lain; unduh DMG lewat browser (agar ada quarantine) → Open Anyway → modal izin → restart → redaksi → drag ke Finder/Slack → shelf → Recall → editor (crop, Pixelate, Copy Text) → aktivasi lisensi.
- docs/RELEASE-1.1.0.md: checklist, angka akhir (RAM idle, puncak editor, latensi, Leaks), SHA-256, status notarisasi ("belum: menunggu Developer ID; langkah notarisasi ada di CLAUDE.md §4"), utang yang masih terbuka.
- FEATURES.md §19 lengkap, BACKLOG berisi v1.2 Snap Scroll + Pin to screen.
- Commit `H6S5: release 1.1.0`. Tag v1.1.0, push, dan unggah DMG HANYA setelah saya menulis izin eksplisit. Setelah DMG diunggah, beri tahu saya nilai NEXT_PUBLIC_DMG_DOWNLOAD_URL dan NEXT_PUBLIC_DMG_SHA256 untuk web.
- Isi baris H6S5 di log. BERHENTI.

=====================================================================
FORMAT LAPORAN AKHIR SETIAP FASE (≤ 30 baris)
=====================================================================
1. Status DoD per butir: ✅ / ◐ (alasan) / ☐.
2. Angka: RAM idle (sebelum → sesudah), puncak bila diukur, test (jumlah/gagal), warning.
3. Commit (hash + pesan) dan file utama yang berubah.
4. Menunggu cek alvin: langkah uji singkat per butir.
5. Keputusan yang perlu saya ambil (pilihan + rekomendasimu dalam 1 kalimat).
Lalu BERHENTI dan tunggu "Setuju, lanjut Fase <n>".

Mulai sekarang dengan LANGKAH 0 lalu FASE 0.
```
