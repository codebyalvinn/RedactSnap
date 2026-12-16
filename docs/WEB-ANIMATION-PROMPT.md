# Prompt Claude Code — RedactSnap Web: cerita scroll dinamis + animasi demo (tambahan Fase 4)

> **Cara pakai (untuk alvin)**
> 1. Salin file ini ke `~/Documents/RedactSnap.dev/RedactSnap/docs/WEB-ANIMATION-PROMPT.md` (atau ke `web/docs/`).
> 2. Jalankan **setelah H6S4a selesai dan disetujui** (fakta, copy, `site.ts`, warna #3C85E2 sudah masuk).
> 3. Buka Claude Code (Opus) di folder app dengan akses web: `cd ~/Documents/RedactSnap.dev/RedactSnap && claude --add-dir ../web`.
> 4. Ketik: `Baca docs/WEB-ANIMATION-PROMPT.md, kerjakan Milestone A0 saja.` Setelah disetujui: `Lanjut A1`, `A2`, … sampai `A6`.
> 5. Prompt ini **melengkapi** `docs/NEXT-PROMPT.md` Fase 4 dan **mengisi H6S4b** (demo v1.1) dalam 7 sub-sesi. H6S4c (Polar sandbox, SEO, Lighthouse) tetap dijalankan sesudahnya.

---

## PROMPT (tempel mulai dari sini)

Kamu engineer frontend tunggal situs RedactSnap (`../web`, Next.js 16 static export, React 19, Tailwind 4, `motion`). Tugas sesi-sesi ini: mengubah landing menjadi **cerita scroll yang sangat dinamis** dengan banyak animasi demo produk, tanpa mengorbankan performa, aksesibilitas, atau kejujuran klaim. SATU milestone (A0–A6) per sesi. Di akhir setiap milestone: laporan singkat berbasis angka dalam Bahasa Indonesia, lalu **BERHENTI dan tunggu persetujuan saya**. Jangan berasumsi: ukur, kutip file:baris, atau tulis "belum diukur".

### 0. Urutan sumber kebenaran
1. `../web/CLAUDE.md` (sudah berisi amandemen W dari H6S4a: klaim boleh/dilarang, token warna, performa, arsitektur). Bila prompt ini bertentangan dengan file itu, **file itu yang menang**, kecuali butir yang prompt ini nyatakan eksplisit sebagai perluasan (§1.9, §1.10).
2. `../web/src/lib/site.ts` = satu-satunya sumber fakta produk di komponen.
3. Fakta app: `CLAUDE.md` (log progres §3), `docs/FEATURES.md`, `docs/AMENDMENTS-v1.2.md`, `docs/SHELF-SPEC.md`, `docs/EDITOR-SPEC.md` + blok "Pintasan editor aktual". Bila kode app berbeda dengan dokumen, kode yang menang; laporkan.
4. Folder app hanya dibaca dari sesi web.

---

## 1. Aturan wajib

1. **Dependensi**: hanya yang sudah ada (`next`, `react`, `react-dom`, `motion`, `tailwindcss`). DILARANG GSAP/ScrollTrigger, Lenis/Locomotive, Three.js/R3F, Lottie, Rive runtime, Spline, paket ikon, font web. Bila kamu yakin ada alasan kuat untuk paket baru: tulis alasan + ukuran gzip + alternatif tanpa paket, lalu BERHENTI dan tanya.
2. **Static export tetap jalan**: `npm run build` menghasilkan `out/` tanpa error. `cacheComponents`/`partialPrefetching` tetap mati. Tanpa route handler dinamis, tanpa `next/image` optimizer (sudah `unoptimized`). Komponen animasi = Client Component sedalam mungkin; `page.tsx` dan pembungkus section tetap Server Component. Sebelum memakai API Next yang tidak ada di `../web/CLAUDE.md`, baca `node_modules/next/dist/docs/`.
3. **Scroll native, tanpa scroll-jacking**: jangan mencegat `wheel`/`touchmove`, jangan smooth-scroll buatan, jangan `scroll-snap` mandatory. Penghalusan hanya pada nilai turunan: `useScroll` → `useSpring(…, scrollSpring)`. Tombol keyboard (Space, PageDown, panah, Home/End) dan anchor nav harus berperilaku normal.
4. **Performa (60 fps)**: animasikan hanya `transform` dan `opacity`. DILARANG menganimasikan `filter`, `backdrop-filter`, `clip-path`, `width/height/top/left`, `box-shadow`, `stroke-dashoffset`/`pathLength`, warna. Blur/pixelate = layer **statis** yang di-crossfade lewat opacity. `will-change: transform` hanya saat scene aktif. Nilai Motion langsung ke `style`; tanpa `useState` per frame; teks angka yang berubah (W×H, hitungan) dirender lewat MotionValue sebagai child `motion.span`, bukan re-render React.
5. **Lazy**: scene di bawah lipatan dirender penuh hanya saat mendekati viewport (`LazyScene`, §5) dengan placeholder berukuran sama persis (CLS 0). Scene di luar viewport: elemen kaca/blur berat disembunyikan (`visibility:hidden` atau `content-visibility:auto` dengan `contain-intrinsic-size` yang benar).
6. **Reduced motion**: `MotionConfig reducedMotion="user"` sudah ada, tetapi itu tidak cukup untuk nilai scroll-scrubbed. Bila `useReducedMotion()` true: tidak ada pin/sticky, tidak ada parallax/3D, tidak ada loop; setiap scene tampil sebagai **kartu statis** berisi frame akhir + caption (state terakhir yang paling informatif). Sandbox interaktif (HUD, editor) tetap bisa dipakai, transisinya instan atau fade ≤ 0,15 dtk.
7. **Aksesibilitas**: mockup dekoratif `aria-hidden` + ringkasan `sr-only` per scene; teks yang dipecah per kata/token untuk animasi punya satu salinan utuh untuk pembaca layar (parent `aria-label` atau `sr-only`, span animasi `aria-hidden`). Semua kontrol bisa keyboard dengan fokus terlihat; toggle = `<button aria-pressed>`. Animasi yang berjalan sendiri > 5 dtk (loop) wajib punya tombol Pause/Play (WCAG 2.2.2) dan berhenti di luar viewport. Sediakan link "Skip the demo" sebelum cerita scroll yang melompat ke `#pricing`. Kontras teks AA, termasuk teks di atas kaca.
8. **Tanpa suara**: tidak ada audio/video autoplay. Tidak ada `<video>` sama sekali kecuali saya minta (semua demo = DOM/SVG).
9. **Mobile (< 768 px) — perluasan**: tidak ada pin panjang. Setiap scene menjadi blok bertumpuk dengan sekuens pendek `whileInView` (sekali jalan, ≤ 1,5 dtk, `viewport={{ once: true, amount: 0.5 }}`) + tombol "Replay". Tablet 768–1023 px: pin dipersingkat setengah. Desktop ≥ 1024 px: versi penuh. Uji 375, 768, 1024, 1440.
10. **Kejujuran klaim — perluasan**: hanya klaim di `../web/CLAUDE.md` §0.3 (setelah amandemen W2). Tegas DILARANG: "notarized", "verified by Apple", "no Gatekeeper warning", "AI"/"powered by AI", pin to screen, teks label, nomor langkah, scroll capture, export ke file, shortcut kustom, deteksi wajah, OCR selain Inggris, auto-update, testimoni/angka unduhan/rating palsu, logo pelanggan. Angka performa **hanya** dari log terukur (§4.4). Perbandingan dengan alat bawaan macOS hanya berisi fakta dari dokumentasi Apple (§3.4). Animasi = ilustrasi; jangan menyiratkan waktu terukur yang tidak ada.
11. **Gaya**: token dari `globals.css` (`accent` #3C85E2, hover #3577CC; tanpa indigo/ungu), spring dari `lib/motion.ts` (tambah preset baru di file itu, jangan angka ajaib di komponen). Copy situs dalam bahasa Inggris. Logo dari `public/brand/`.
12. **Data demo jelas palsu**: `example.com`, `sk_test_…`, telepon `555`, kartu `4111 1111 1111 1111`, IP dari blok dokumentasi `192.0.2.x`/`203.0.113.x`. Semua di `lib/demo-data.ts`.
13. **Git**: commit per milestone berprefix `H6S4b-A<n>:`. Tanpa push, tanpa deploy.

---

## 2. Referensi gaya: oryzo.ai (pola saja, jangan salin)

Apa yang bisa saya verifikasi (riset 16 Des 2026): HTML/JS oryzo.ai **tidak bisa dibaca langsung** dari lingkungan riset (akses diblokir; hanya teks halaman yang terbaca), jadi detail kode tidak diketahui. Sumber sekunder:
- Teks halaman: urutan hero → klaim utama → demo interaktif → spread "majalah" → fitur satu per satu masing-masing dengan widget interaktif kecil (tombol encode/decode, slider "temperature", angka koefisien gesek) → keberlanjutan → ulasan → perbandingan tier → footer. Ada teks "Scroll to continue".
- Blog Lusion (pembuatnya) bag. 2: situs adalah "linear scrolling web experience"; kamera 3D mengikuti jalur scroll; adegan mikroskop dengan *loop scroll horizontal*; tampilan bisa di-drag. Bag. 3: transisi antarsection bergaya majalah lama dengan tipografi berbeda; close-up dengan zoom ekstrem; prototipe motion dibuat di Rive. Implementasi WebGL/Three.js dijanjikan di bagian lanjutan.
- Ulasan utsubo.com: satu objek hero dirender langsung di Three.js "with real weight and inertia", scroll menggerakkan kamera menembus kedalaman sumbu Z, bukan menggeser lapisan 2D.

Pola yang **diambil** (diterjemahkan ke DOM + `motion`, tanpa WebGL):
| Pola oryzo | Terjemahan RedactSnap |
|---|---|
| Satu objek hero yang "berbobot", kamera maju menembus kedalaman | Jendela macOS mockup dalam kontainer `perspective`; scroll = `rotateX`, `scale`, `translateZ`/`translateY` (dorongan kamera), dihaluskan `useSpring` (inersia) |
| Linear scroll story, section di-pin | Kontainer `sticky` per scene, progres 0–1 dipetakan ke frame |
| Setiap fitur punya widget interaktif kecil | HUD toggle, keyboard yang bisa ditekan, sandbox editor, meter jaringan |
| Loop/geser horizontal dari scroll vertikal | Snap Shelf: kartu bergeser ke samping saat pengguna scroll turun |
| Zoom ekstrem ke detail | Zoom ke satu token yang diblur (detail kotak merah 1,5 pt) |
| Transisi bergaya editorial | Pemisah antar-bab: nomor bab besar + satu kalimat, reveal per kata |

Yang **tidak** diambil: aset, kode, model 3D, copy, warna, tipografi, nama, humor "fictional product", klaim "Powered by AI", testimoni. Jangan membuka atau menyalin sumber mereka.

---

## 3. Animasi khusus: shortcut ⌘⇧X vs ⇧⌘4 (keyboard + jari)

### 3.1 Tujuan
Menunjukkan secara visual bahwa pintasan RedactSnap berada dalam satu jangkauan tangan kiri di dua baris bawah, sedangkan pintasan bawaan ⇧⌘4 menuntut jari meraih baris angka, lalu masih ada langkah memilih area dan **tanpa redaksi otomatis**. Ini ilustrasi ergonomi, bukan uji kecepatan.

### 3.2 Komponen
- `mockups/MacKeyboard.tsx`: SVG keyboard ANSI MacBook **separuh kiri** (cukup: baris angka `` ` 1 2 3 4 5 6 ``, `Q…Y`, `A…H`, `⇧ Z X C V B`, `fn ⌃ ⌥ ⌘ space`). Satuan 1u = 1 tombol. Lebar: `⇧` kiri 2,25u; `⌘` 1,25u; lainnya 1u; jarak antartombol 0,1u. Geometri dari array data (`keyboardLayout.ts`), bukan path tangan. Label tombol: simbol + teks kecil (`⌘ command`, `⇧ shift`), system font. Props: `pressed: MotionValue<number>[]` atau `highlight: KeyId[]`.
- `mockups/Keycap` (pakai ulang `<Kbd>` bila ada untuk teks; di SVG dibuat `<g>`): dua layer, permukaan dan bayangan. Tekan = permukaan `translateY(+2px)` + layer glow aksen opacity 0→1 + bayangan opacity 1→0,4. Tanpa animasi warna.
- `mockups/Hand.tsx`: tangan kiri **ilustrasi datar buatan sendiri** (SVG path sederhana: telapak + 5 jari sebagai kapsul membulat, warna netral `ink`/10% fill + outline hairline, bukan foto, bukan aset berlisensi, bukan emoji). Setiap jari = `<g>` dengan `transform-origin` di buku jari; gerak hanya `rotate` + `translate` + `scaleY` kecil (jari "menjulur"). Ujung jari diberi titik kontak (lingkaran aksen 10px, opacity) agar posisi tekan terbaca walau tangan semi-transparan (opacity tangan 0,85, di atas keyboard).
- `mockups/ReachLine.tsx`: garis putus-putus antar pusat tombol yang ditekan + label jarak dalam **satuan tombol** yang dihitung dari geometri `keyboardLayout.ts` (mis. "≈ 1 key apart"). Angka ini fakta geometri diagram, boleh ditampilkan dengan catatan kecil "measured on this diagram (MacBook ANSI layout)". Hitung lewat fungsi, jangan ditulis manual.
- `sections/story/ShortcutScene.tsx`: dua panel berdampingan (desktop) / atas-bawah (mobile), label "RedactSnap" vs "Built-in screenshot".

### 3.3 Penempatan jari (tangan kiri)
| Pintasan | Kelingking | Ibu jari | Jari ketiga |
|---|---|---|---|
| RedactSnap ⌘⇧X | ⇧ kiri | ⌘ kiri | Jari manis di X (posisi alami: tepat di bawah S, home row) |
| Bawaan ⇧⌘4 | ⇧ kiri | ⌘ kiri | Telunjuk meraih 4 (tiga baris di atas home row); telapak bergeser naik dan jari merentang |

Tulis pintasan RedactSnap memakai `product.shortcut` dari `site.ts` (saat ini `⌘⇧X`; tombolnya sama dengan ⇧⌘X, urutan penulisan tidak mengubah makna). Pintasan bawaan ditulis `⇧⌘4` dan disimpan di `site.ts` sebagai `builtInScreenshot` (lihat §3.4).

### 3.4 Fakta pembanding yang boleh dipakai (sumber: Apple Support "Take a screenshot on Mac", support.apple.com/102646)
- ⇧⌘4: tekan lalu lepas ketiga tombol, pointer menjadi crosshair, seret untuk memilih area, lepas untuk mengambil.
- Secara bawaan screenshot disimpan ke desktop; untuk ke Clipboard harus menambah Control (⌃⇧⌘4) atau Control-klik thumbnail.
- Alat bawaan tidak memblur data sensitif secara otomatis (tidak ada fitur itu di halaman Apple; tulis sebagai "no automatic redaction").
Simpan di `site.ts`: `builtInScreenshot = { keys: ["⇧","⌘","4"], savesTo: "Desktop (default)", clipboardNeeds: "⌃", autoRedaction: false, source: "https://support.apple.com/102646" }`. Jangan menulis angka detik/persen/"3× faster".

### 3.5 Koreografi (desktop, scene di-pin 300vh, progres p 0–1)
| p | Panel kiri: RedactSnap | Panel kanan: Built-in |
|---|---|---|
| 0,00–0,10 | Keyboard + tangan masuk: `opacity 0→1`, `y 24→0`, `rotateX 18°→8°` (kamera sedikit miring), `ease.outExpo` | Sama, sinkron |
| 0,10–0,30 | Jari mendarat berurutan ⇧ → ⌘ → X (offset 0,03 p per jari ≈ 60 ms bila diputar sebagai loop); keycap tertekan; ReachLine muncul "≈ 1 key apart" (angka dari fungsi) | Telapak bergeser naik (`translateY −1,6u`), telunjuk `scaleY 1→1,25` + `rotate −12°` meraih 4; ⇧ dan ⌘ tertekan; ReachLine panjang ke 4 |
| 0,30–0,45 | Tahan; layar mini di atas keyboard: crosshair muncul | Tahan; crosshair muncul |
| 0,45–0,70 | Seleksi area → token sensitif langsung tertutup kotak blur bertahap (pakai ulang `RedactToken`), badge "Copied ✓" | Seleksi area → thumbnail di pojok, file "Screenshot … .png" mendarat di desktop mini; token **tetap terbaca** dengan ikon peringatan kecil (warna `warn`) |
| 0,70–0,90 | Caption final muncul | Caption final + chip "+⌃ to copy" |
| 0,90–1,00 | Kedua panel mengecil `scale 1→0,96`, transisi ke scene berikut | |

Caption (Inggris, jujur):
- Kiri: "**⌘⇧X** — one hand, bottom two rows. Select, and it's already blurred and copied."
- Kanan: "**⇧⌘4** — reach for the number row, select, then redact by hand. Saves to Desktop unless you add **⌃**."
- Catatan kecil di bawah: "Illustration. Built-in behavior per Apple Support."

Versi loop (mobile & mode hover desktop): siklus 4,0 dtk, keyframe waktu = p × 4,0 dtk; jari: tekan 120 ms `spring.snappy`, tahan 250 ms, lepas 160 ms; tombol Pause/Replay; berhenti di luar viewport. Reduced motion: dua gambar statis (tangan dalam posisi tekan + ReachLine + caption), tanpa loop.

Interaksi (widget kecil ala oryzo): saat scene terlihat, menekan ⌘⇧X sungguhan di keyboard pengguna **tidak boleh dicegat** (itu pintasan app sungguhan bila terpasang). Sebagai gantinya, keycap di diagram bisa diklik/disentuh (`button`, `aria-label="Press Command"`), dan bila ketiganya aktif, animasi panel kiri dimainkan.

### 3.6 Pakai ulang untuk ⌥⌘X
`MacKeyboard` + `Hand` dipakai lagi kecil di scene Recall (⌥ dan ⌘ bersebelahan di baris bawah, X satu baris di atas). Tanpa panel pembanding.

---

## 4. Skenario scroll-driven per scene (desktop ≥ 1024 px)

Konvensi: `StoryScene` = kontainer `relative h-[Nvh]` + anak `sticky top-0 h-[100svh]`; `p` = progres scene yang dihaluskan. `seg(p, a, b)` = progres lokal 0–1 di rentang [a,b] (clamp). Easing scrub: linear pada `p` (inersia dari spring); easing peristiwa diskret (HUD muncul, Copied ✓): preset `motion.ts`. Total panjang cerita ≤ 2000vh; setiap scene punya `id` untuk anchor nav dan indikator bab (titik progres kecil di sisi kanan, `aria-hidden`, plus nav bab yang bisa difokus).

### 4.0 Hero (pin 160vh)
- **Tujuan:** objek hero "berbobot": jendela macOS berisi dashboard dengan data sensitif, menyambut dengan kamera yang mendekat.
- **Saat load (bukan scroll):** H1 **sudah terlihat di HTML statis** (elemen LCP; jangan mulai dari `opacity 0`). Animasi load hanya pada elemen sekunder: eyebrow dan CTA `y 12→0` + opacity, stagger 60 ms, `ease.outExpo` 0,6 dtk.
- **Scroll:** `seg(p,0,0.6)`: jendela `rotateX 22°→0`, `scale 0.86→1`, `y 80→0` (perspective 1200px pada parent). Wallpaper gradien (aksen #3C85E2 → #5B9BF0 / #C5D7F1) dua lapis parallax: `y` 0,3× dan 0,15× kecepatan scroll. `seg(p,0.6,1)`: ikon menu bar RedactSnap berdenyut sekali (`scale 1→1,15→1`), keycap ⌘⇧X kecil muncul di bawah headline sebagai jembatan ke scene 4.1.
- **Reduced motion/mobile:** jendela datar, tanpa parallax.

### 4.1 Shortcut ⌘⇧X vs ⇧⌘4 (pin 300vh) — lihat §3.

### 4.2 Alur ⌘⇧X: seleksi (pin 200vh)
- **Tujuan:** pengalaman memilih area.
- **Frame:** `0–0.15` keycap ⌘⇧X menyala; `0.15–0.3` overlay dim `opacity 0→0.25`; `0.3–0.75` cursor crosshair bergerak sepanjang path (translate), persegi seleksi tumbuh dengan `scaleX/scaleY` dari origin kiri atas (bukan width/height), label W×H = MotionValue yang dibulatkan, ditampilkan sebagai child `motion.span`; `0.75–1` lepas: kilatan halus (overlay putih opacity 0→0.15→0, 120 ms).
- **Easing:** cursor mengikuti `p` + `useSpring(scrollSpring)`; kilatan `duration.fast`.

### 4.3 Redaksi blur per token (pin 220vh)
- **Tujuan:** OCR on-device menemukan token, lalu blur muncul satu per satu.
- **Frame:** `0–0.25` garis pindai (div tipis aksen, opacity 0,6) bergerak `translateY` dari atas ke bawah area; setiap baris yang dilewati mendapat underline tipis sesaat (opacity). `0.25–0.8` per token sensitif berurutan (email → `sk_test_` → telepon → kartu → IP; tiap token jendela 0,1 p): (a) bracket sudut muncul `scale 1.1→1` + opacity, (b) layer blur statis token `opacity 0→1`, (c) outline merah 1,5 pt `opacity`, (d) chip kategori ("Email", "API key", …) naik `y 6→0`. Penghitung "N redacted" = MotionValue (0→5). `0.8–1` zoom ekstrem ke satu token (`scale 1→2.4` pada kontainer konten, origin di token) agar kotak merah dan blur terlihat detail, lalu kembali.
- **Implementasi blur:** `RedactToken` merender teks asli dan duplikat dengan `filter: blur(6px)` **statis** di layer terpisah; hanya opacity yang dianimasikan. Maks 8 layer blur terlihat bersamaan.
- **Caption:** "On-device Apple Vision OCR finds emails, API keys, phone numbers, card numbers and IPv4 addresses."

### 4.4 Timeline waktu (blok kecil di akhir 4.3, tidak di-pin)
- **Tujuan:** tunjukkan bahwa seluruh alur selesai cepat, **hanya dengan angka terukur**.
- **Sumber angka (urut prioritas):** `docs/PERF-H6.md` → `docs/AUDIT-H6.md` → log progres `CLAUDE.md` §3 (H3S1). Saat prompt ini ditulis, satu-satunya angka yang tercatat: latensi seleksi dilepas → clipboard siap **219–478 ms untuk 1440×900 pt** (log H3S1, dikutip di NEXT-PROMPT Fase 2), mesin Apple Silicon. Verifikasi di file sumber; jika tidak ketemu, timeline tampil **tanpa angka**.
- **Data:** `site.ts` `perf = { selectionToClipboard: { label: "219–478 ms", area: "1440×900 pt", machine: "<model Mac dari log>", source: "log H3S1" } }` (isi dari sumber, jangan menebak model Mac).
- **Visual:** bar horizontal 4 tahap (Capture → OCR → Detect → Blur & copy) tanpa durasi per tahap kecuali log punya angka per tahap; bar terisi dengan `scaleX 0→1` (origin kiri) dipicu `whileInView`, durasi animasi 0,8 dtk (animasi, bukan klaim). Teks: "Under half a second in our tests (219–478 ms, 1440×900 pt selection, Apple Silicon)." Bila angka baru dari PERF-H6 lebih rendah/tinggi, pakai yang baru dan sesuaikan kalimat; "under a second" hanya bila maksimum < 1000 ms.

### 4.5 Quick HUD toggle (pin 160vh, berakhir interaktif)
- **Tujuan:** pengguna merasakan klik kotak untuk blur/unblur.
- **Frame:** saat `p > 0.15` (peristiwa, bukan scrub): HUD muncul fade + slide 8 px dalam `duration.hud` (0,18 dtk, sama dengan app) di pojok kanan bawah. `0.3–0.6`: cursor demo bergerak ke satu kotak dan mengklik sekali (kotak unblur, header "4 redacted · Copied ✓" berkedip warna `ok` lewat opacity layer), lalu klik lagi (blur kembali). `p > 0.6`: label "Try it" muncul; semua kotak menjadi `<button aria-pressed>` yang bisa diklik/Space/Enter; state React lokal, tidak bergantung scroll.
- **Header:** hitungan = jumlah `aria-pressed=true`; "Copied ✓" tampil 1,4 dtk tiap toggle.

### 4.6 Snap Shelf + Genie (pin 260vh)
- **Tujuan:** riwayat terenkripsi lokal di bawah ikon menu bar, drag ke chat dengan Genie.
- **Frame:** `0–0.15` klik ikon menu bar (cursor) → shelf kaca horizontal turun (`y −8→0`, opacity, `spring.panel`). `0.15–0.55` **scroll horizontal dari scroll vertikal** (pola oryzo): baris kartu `translateX` dari 0 ke −(lebar konten − lebar shelf); fade tepi kanan statis, fade kiri `opacity` muncul setelah geser. `0.55–0.9` satu kartu di-drag ke composer chat (mockup `SlackComposer`, nama generik "Chat" bila tidak boleh meniru merek): **Genie**.
- **Genie hanya transform:** gambar kartu dipecah menjadi 10 strip horizontal (div dengan background-position berbeda, gambar yang sama). Setiap strip `i` mendapat `translateX/translateY` menuju titik tujuan dengan delay `i × 0,018 p`, `scaleX` mengecil lebih cepat untuk strip yang lebih dekat ke tujuan, `skewX` kecil (≤ 8°) sesuai arah; akhir: strip menyatu jadi lampiran (opacity crossfade ke thumbnail utuh). Lintasan `spring.gentle` bila dimainkan sebagai peristiwa. Maks 10 strip; uji long task.
- `0.9–1`: lampiran mendarat di composer, badge "Ready to send". Opsional (toggle kecil "What if you drop it nowhere?"): Genie terbalik ke ikon menu bar + denyut ikon, sesuai SHELF-SPEC §3.
- **Caption:** "Snap Shelf keeps your recent redacted snaps, encrypted on your Mac. Drag one straight into a chat."

### 4.7 Recall HUD ⌥⌘X (pin 120vh)
- **Frame:** `0–0.3` keyboard kecil + tangan (§3.6) menekan ⌥⌘X; `0.3–0.5` Recall HUD muncul (`duration.hud`); `0.5–1` entri berganti dengan `←`/`→` (keycap panah menyala, kartu `translateX` + opacity), tanpa kotak toggle (sesuai SHELF-SPEC: Recall tidak punya kotak toggle).
- **Caption:** "Missed it? ⌥⌘X brings back your recent snaps from the keyboard."

### 4.8 Editor (pin 340vh, lalu sandbox)
- **Tujuan:** setiap alat editor punya momen satu-per-satu, lalu pengguna boleh mencoba.
- **Bab (tiap ≈ 0,14 p), keycap pintasan menyala di toolbar mockup sesuai blok "Pintasan editor aktual":**
  1. **Open (E)**: dari kartu shelf/HUD, ikon Edit → jendela editor membesar (`scale 0.9→1`, opacity).
  2. **Crop (C)**: bingkai crop menyusut dengan `scale` pada overlay; area di luar redup (layer opacity); `↩` menerapkan: konten `scale`/`translate` agar area crop memenuhi kanvas.
  3. **Blur → Pixelate → Solid Bar (B, ⇧B)**: satu kotak sensor manual; tiga layer statis (blur CSS statis, pixelate = SVG grid blok berwarna yang dibangun sekali dari `demo-data`, solid bar = div hitam) di-crossfade.
  4. **Sensor Teks (S)**: kata-kata hasil OCR berbingkai tipis; cursor memilih dua kata → keduanya tersensor (layer opacity).
  5. **Salin teks (T)**: panel "Clipboard" bergeser masuk berisi teks hasil salin; kata yang tersensor **tidak ikut** (tampil sebagai celah/`[redacted]` sesuai perilaku app di FEATURES.md; jangan mengarang placeholder).
  6. **Anotasi (A panah, H sorot, P pena, M marker, warna 1–5)**: panah = SVG statis yang muncul dengan `scale` dari pangkal + opacity (bukan pathLength); sorot = persegi kuning `scaleX 0→1`.
  7. **Color picker (I)**: loupe bulat mengikuti cursor (translate), chip "#3C85E2 · RGB 60 133 226" muncul (contoh warna diambil dari mockup), "Copied ✓".
- **Sandbox (setelah p > 0.95 atau di blok terpisah di bawah):** toolbar mini dengan 5 alat (Crop, Censor style B/⇧B, Text Censor S, Copy Text T, Arrow A) yang bisa diklik/keyboard (hanya saat sandbox fokus; jangan mencegat tombol di luar fokus). Undo `⌘Z` di dalam sandbox. Nama alat persis seperti di UI app (cek FEATURES.md/Guide; "Sensor Teks" ditulis dengan nama Inggris yang dipakai UI app) — jangan mengarang label.
- Larangan: tidak menampilkan teks label, nomor langkah, pin to screen, export ke file.

### 4.9 Privasi lokal (pin 150vh)
- **Tujuan:** data tidak keluar dari Mac.
- **Frame:** `0–0.6` pipeline `⌘⇧X → ScreenCaptureKit → Vision OCR → Pattern + Luhn → Blur → Clipboard` menyala node demi node (node `scale 0.96→1` + opacity; konektor = div `scaleX 0→1`, origin kiri). Di sisi kanan, **meter jaringan** palsu "Network during capture: 0 requests" dengan grafik datar (garis statis, tanpa paket bergerak); `0.6–1` satu "paket" mencoba keluar menuju ikon awan dan memudar sebelum batas Mac (opacity), awan tetap abu-abu dengan label "No server".
- **Caption & kartu:** hanya klaim §0.3: zero telemetry, no server, satu-satunya request jaringan = aktivasi lisensi saat Activate ditekan, hanya izin Screen Recording. "Hardened Runtime" hanya bila `site.ts` menandainya terverifikasi. Tanpa kata "notarized".

### 4.10 Harga & CTA (tidak di-pin)
- **Frame (`whileInView`, sekali):** kartu Lifetime naik `y 40→0`, `rotateX 8°→0` (perspective), opacity; harga dari `product.price.label` ($9.99) **terlihat di HTML statis** (jangan dianimasikan dari opacity 0 tanpa fallback; jangan efek hitung angka). Keycap ⌘⇧X kecil sebagai penutup: "20 free redactions to try." Tombol ke `links.download` dan `links.checkout`.
- Catatan "Payments by Polar (Merchant of Record)". Tidak ada badge Apple/notarized.

### 4.11 Pemisah bab (editorial, ala oryzo)
Di antara kelompok scene (Capture · Review · Recall · Edit · Privacy): nomor bab besar `text-display` + satu kalimat, reveal per kata (`y 0.4em→0` + opacity, stagger 30 ms, `whileInView`). Tipografi tetap system stack (tanpa font web); variasi lewat weight/tracking saja.

---

## 5. Struktur file yang disarankan

```
web/src/
├── lib/
│   ├── site.ts                # + shortcuts {capture, recall, editor}, editorTools, perf, builtInScreenshot
│   ├── motion.ts              # + preset: keyPress, genieStrip, chapterReveal (tanpa angka di komponen)
│   ├── demo-data.ts           # token palsu + posisi kotak + teks OCR editor
│   ├── keyboardLayout.ts      # geometri ANSI kiri dalam u + fungsi keyDistance(a,b)
│   └── scroll/
│       ├── useSceneProgress.ts   # useScroll(target, ["start start","end end"]) + useSpring(scrollSpring); mengembalikan {p, enabled}
│       ├── seg.ts                # seg(p,a,b) → MotionValue 0–1 (useTransform + clamp)
│       ├── useStoryMode.ts       # "full" | "short" | "static" dari breakpoint + useReducedMotion
│       └── useInViewPause.ts     # jeda loop saat keluar viewport / tab tersembunyi
├── components/
│   ├── ui/        # Kbd, PauseButton, ReplayButton, SkipLink, ChapterNav
│   ├── mockups/   # MacKeyboard, Hand, ReachLine, MacWindow, MenuBar, SelectionOverlay, RedactToken,
│   │              # QuickHUD, SnapShelf, GenieStrips, RecallHUD, EditorMock, NetworkMeter, LatencyBar, ChatComposer
│   └── sections/
│       ├── story/ # StoryScene (pin generik + LazyScene + fallback statis), HeroScene, ShortcutScene,
│       │          # CaptureScene, RedactScene, HudScene, ShelfScene, RecallScene, EditorScene, PrivacyScene, ChapterBreak
│       └── Pricing, FAQ, Footer (yang sudah ada)
```
Aturan: mockup murni dikendalikan props (`p: MotionValue<number>` atau state), tidak membaca scroll; hanya `StoryScene`/scene yang memanggil `useSceneProgress`. Setiap scene mengekspor `StaticFrame` (versi kartu statis) yang dipakai untuk reduced motion, mobile fallback, dan `<noscript>`/pra-hidrasi. `LazyScene` = IntersectionObserver `rootMargin: "100% 0px"`, placeholder setinggi scene. Pertimbangkan `LazyMotion` + `m` (features `domAnimation`) bila anggaran JS terlampaui; ukur dulu.

Sebelum membuat file baru, **audit komponen yang sudah ada** (hasil M1–M4 dan H6S4a, situs live di redactsnap.getnimbus.cloud): perluas dan pakai ulang, jangan membangun ulang dari nol. Bila nama/struktur sudah berbeda dari saran di atas, ikuti yang ada dan catat pemetaannya.

---

## 6. Milestone (satu per sesi, BERHENTI di akhir masing-masing)

| ID | Isi | Berhenti dengan |
|---|---|---|
| **A0** | Audit read-only: inventaris section/komponen yang ada, ukuran JS first-load dan `out/` dari `npm run build`, Lighthouse mobile baseline (atau "belum diukur"), cek angka perf di log app (§4.4), tabel pemetaan scene → komponen yang ada, daftar risiko. Tanpa perubahan kode. | `docs/WEB-ANIM-PLAN.md` (≤ 1 halaman) + pertanyaan untuk saya |
| **A1** | Infrastruktur: `lib/scroll/*`, `keyboardLayout.ts`, `StoryScene`, `LazyScene`, `useStoryMode`, SkipLink, ChapterNav, PauseButton; scene Hero 4.0 | Rekaman/screenshot 1440 + 375, angka bundle sebelum/sesudah |
| **A2** | ShortcutScene §3 (keyboard, tangan, ReachLine, perbandingan, loop + Pause, fallback statis), Recall keyboard kecil | Saya menyetujui ilustrasi tangan & caption |
| **A3** | Capture 4.2 + Redact 4.3 + LatencyBar 4.4 + pemisah bab | Angka latensi yang dipakai + sumbernya |
| **A4** | HUD 4.5 + Shelf/Genie 4.6 + Recall 4.7 | Hasil uji long task saat Genie |
| **A5** | Editor 4.8 + sandbox | Daftar label alat yang dicocokkan dengan app |
| **A6** | Privacy 4.9, Pricing 4.10, polish mobile/tablet/reduced motion, audit performa + a11y lengkap, tracker `web/README.md` + log | DoD §7 lengkap dengan angka |

Setiap milestone: kerja inkremental (satu komponen → `npm run build` → lanjut), `lint` + `typecheck` sebelum scene berikutnya, grep klaim terlarang di akhir: `grep -rniE "notariz|verified by apple|gatekeeper|powered by ai|\bAI\b|pin to screen|step number|export to file|auto-update" src/` (jelaskan setiap hasil). Berhenti lebih awal dan tanya bila: perlu dependensi baru, fakta antardokumen bertentangan, angka perf tidak ditemukan, atau DoD gagal setelah 2 percobaan.

---

## 7. Definition of Done (terukur, kumulatif sampai A6)

- [ ] `npm run build`, `npm run lint`, `npm run typecheck`: 0 error, 0 warning baru; `out/` tersaji via `npm start` tanpa 404/error console.
- [ ] Lighthouse **mobile** (Chrome DevTools, mode Navigation, Incognito): Performance ≥ 95, Accessibility = 100, Best Practices = 100, SEO = 100; LCP < 1,8 dtk; TBT < 100 ms; CLS = 0 (toleransi maks 0,01, dijelaskan). Desktop: Performance ≥ 98. Tidak ada skor yang turun dari baseline A0; bila turun, tulis penyebab dan perbaikannya.
- [ ] Anggaran: JS first-load `/` ≤ 180 KB gzip **dan** penambahan dari baseline A0 ≤ 35 KB gzip; `out/` ≤ 2 MB; tanpa raster baru > 200 KB.
- [ ] Performance panel (4× CPU throttle, scroll penuh dari atas ke bawah dengan PageDown dan trackpad): tidak ada long task > 50 ms; tidak ada "Layout" atau "Recalculate style" besar per frame; frame drop terlihat < 5% di Mac Apple Silicon tanpa throttle. Catat apa yang diukur dan alatnya.
- [ ] DevTools Network: 0 request pihak ketiga.
- [ ] `prefers-reduced-motion: reduce` (DevTools Rendering → Emulate): tanpa pin/parallax/loop; semua scene tampil sebagai kartu statis yang bisa dipahami; sandbox tetap jalan. Screenshot 1440 + 375 dilampirkan.
- [ ] Keyboard-only: SkipLink, ChapterNav, PauseButton, keycap diagram, kotak HUD (`aria-pressed` benar), sandbox editor, CTA; fokus selalu terlihat; tidak ada pintasan global yang dicegat.
- [ ] VoiceOver (Safari): setiap scene terbaca sebagai ringkasan satu-dua kalimat; teks yang dipecah per kata tidak dibaca terpotong.
- [ ] Loop > 5 dtk punya Pause; loop berhenti di luar viewport dan saat tab tersembunyi.
- [ ] Tampilan benar di 375, 768, 1024, 1440, 1920; Safari terbaru, Chrome terbaru, Firefox terbaru (catat versi).
- [ ] Tanpa JS: H1, subheadline, CTA, daftar fitur ringkas, harga, FAQ tetap terlihat.
- [ ] Klaim: grep §6 bersih; setiap angka di situs punya sumber di `site.ts` (`source`); caption perbandingan ⇧⌘4 sesuai §3.4.
- [ ] `web/README.md`: tracker A0–A6 dicentang, log berisi tanggal, JS first-load, skor Lighthouse, catatan.

---

## 8. Format laporan akhir setiap milestone (Bahasa Indonesia, padat)
1. Yang selesai (daftar file baru/berubah).
2. Angka: JS first-load sebelum/sesudah, `out/` size, Lighthouse (bila diukur), long task terbesar.
3. DoD milestone: lulus/gagal per butir, dengan bukti.
4. Keputusan yang saya perlukan (maks 3, masing-masing dengan rekomendasi).
5. Commit hash. Lalu BERHENTI.

(Akhir prompt)

---

## Ringkasan untuk alvin
- **Dibuat:** prompt tambahan Fase 4 (Opus) untuk cerita scroll dinamis: 11 scene (hero → ⌘⇧X vs ⇧⌘4 dengan keyboard + tangan SVG → seleksi → blur per token → timeline latensi → HUD → Shelf + Genie → Recall → editor + sandbox → privasi → harga), 7 milestone A0–A6 dengan titik berhenti, DoD terukur.
- **oryzo.ai:** HTML-nya tidak bisa dibaca langsung; pola diambil dari teks halaman, blog Lusion, dan ulasan (linear scroll + kamera menembus kedalaman, widget interaktif per fitur, geser horizontal, zoom ekstrem). Diterjemahkan ke DOM + `motion`, tanpa WebGL/GSAP.
- **Pakai:** salin ke `RedactSnap/docs/`, jalankan setelah H6S4a disetujui, mulai `kerjakan Milestone A0 saja`. Ini menggantikan H6S4b sekali jalan; H6S4c tetap sesudahnya.
- **Keputusan darimu:** (1) setuju H6S4b dipecah jadi 7 sesi; (2) boleh tampilkan angka latensi 219–478 ms (log H3S1) di situs, atau tanpa angka; (3) mockup chat generik "Chat" atau tetap gaya Slack.
