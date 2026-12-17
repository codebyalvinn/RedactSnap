> **Digantikan 2026-12-17** oleh `web/docs/REACH-DIAGRAM-PROMPT.md`: tangan dihapus dari situs. Jangan dijalankan lagi.

# Prompt perbaikan: tangan di demo shortcut (⌘⇧X vs ⇧⌘4)

> Tempel blok di bawah ke Claude Code (Opus) di folder `web/` repo RedactSnap. Default = **Opsi A (SVG prosedural)**. Bila alvin memilih three.js, ganti baris `OPSI:` menjadi `B`.
> Mengubah `docs/WEB-ANIMATION-PROMPT.md` §3.2 (Hand.tsx) dan §3.5 (koreografi tangan). Bagian lain §3 tetap.

## Kenapa A, bukan three.js (ringkas)

| | A. SVG prosedural (rangka + IK) | B. three.js, model 3D ber-rig |
|---|---|---|
| Ukuran JS | ±5–10 KB (kode sendiri) | three r187 minimal ±134 KB gzip (diukur: WebGLRenderer + SkinnedMesh + lampu, esbuild minify) + GLTFLoader + model GLB 0,3–1,5 MB |
| Dependensi | nol | `three` (butuh izin, CLAUDE.md §5) |
| Aset | dibuat sendiri | model tangan ber-rig berlisensi komersial (CC0/CC-BY + atribusi); harus disediakan/disetujui alvin |
| Pose & sinkron ke tombol | ujung jari dihitung dari koordinat tombol (tepat) | rig + IK 3D + kamera harus disejajarkan dengan keyboard SVG/3D; banyak tuning |
| Risiko visual | bisa tetap "kartun" bila shading lemah | uncanny valley (kulit plastik, jari kaku) bila rig/material kurang bagus |
| Lighthouse ≥ 95 / out ≤ 2 MB | aman | berisiko di mobile (parse JS + WebGL), harus lazy + fallback |

Penyebab hasil sekarang jelek bukan karena SVG, tapi karena tangan digambar sebagai satu gumpalan + 5 kapsul tanpa anatomi, berada di atas keyboard dan menutupi label tombol. Opsi A memperbaiki akar masalah itu.

---

```
Perbaiki ilustrasi tangan pada ShortcutScene (⌘⇧X vs ⇧⌘4) dan pemakaian ulangnya di scene Recall (⌥⌘X).
OPSI: A

BACA DULU: CLAUDE.md (web), docs/WEB-ANIMATION-PROMPT.md §3 (komponen, penempatan jari §3.3, koreografi §3.5, loop & reduced motion), src/components/mockups/{Hand,MacKeyboard,ReachLine}.tsx, keyboardLayout.ts, src/components/sections/story/ShortcutScene.tsx, src/lib/motion.ts. Prompt ini menggantikan §3.2 bagian Hand.tsx dan baris "tangan" di §3.5. Aturan CLAUDE.md lain tetap berlaku (nol dependensi baru tanpa izin, static export, token warna, anggaran 180 KB first-load).

MASALAH SEKARANG (dari screenshot alvin, Safari, desktop):
1. Telapak berupa gumpalan abu-abu besar yang naik dari bawah panel dan menutupi baris bawah (fn, control, option, command, Z, C, V tidak terbaca).
2. Jari = 5 kapsul lurus seragam ("pil"), tanpa ruas, kuku, lancip, atau lengkung; tidak tampak seperti tangan.
3. Jari yang tidak dipakai ikut terentang dan menutupi tombol lain (D, S, R, E di panel kanan).
4. Tombol yang ditekan tertutup tangan; satu-satunya penanda adalah titik biru di atas jari.
5. Warna abu-abu datar opacity ±0,85 tanpa bayangan, jadi tangan terlihat "melayang", bukan menekan.

TUJUAN VISUAL (kriteria lolos, dicek per screenshot):
V1. Dari jarak normal, orang langsung membacanya sebagai tangan kiri manusia yang mengetik dari bawah-kiri, bukan sarung tangan/blob.
V2. Anatomi: 4 jari + ibu jari dengan proporsi nyata (panjang relatif telunjuk:tengah:manis:kelingking ≈ 0,94:1:0,96:0,78; ibu jari lebih pendek dan lebih tebal, berpangkal di sisi kanan bawah telapak untuk tangan kiri), lebar jari mengecil ke ujung (lancip ±25%), 3 ruas per jari (2 untuk ibu jari) dengan lipatan ruas tipis, kuku di ruas ujung jari yang terlihat.
V3. Hanya jari aktif yang terentang ke tombolnya; jari lain menekuk (terlihat pendek karena foreshortening dari atas: hanya buku jari + sebagian ruas tengah) dan tidak menutupi tombol yang ditekan.
V4. Semua tombol yang ditekan 100% terbaca: label + highlight tombol tidak tertutup apa pun. Tombol lain boleh tertutup sebagian, tetapi maksimal 2 tombol per panel tertutup > 50%.
V5. Pergelangan + lengan baju keluar dari tepi bawah panel; telapak tidak lebih tinggi dari baris ⇧ (panel kiri). Di panel kanan telapak boleh naik maks 1 baris, telunjuk yang merentang ke 4.
V6. Kontak terasa: bayangan lembut di keyboard di bawah tangan (offset ke bawah-kanan, blur), ujung jari sedikit "tenggelam" saat menekan (bayangan ujung mengecil), keycap tertekan sesuai §3.2.
V7. Kulit netral non-rasial yang terang-sedang (bukan abu-abu mati), dengan gradasi lembut (lebih terang di punggung buku jari, lebih gelap di tepi). Lengan baju warna netral (ink-2 atau abu muda) agar tidak bersaing dengan aksen biru. Warna kulit dan baju disimpan sebagai konstanta mockup di satu file (diizinkan CLAUDE.md untuk mockups/).
V8. Sama bagusnya di 1x dan 2x, di lebar panel 320 px sampai 560 px, light mode.

OPSI A: SVG PROSEDURAL (DEFAULT)

Prinsip: jangan menggambar tangan sebagai path tangan bebas yang ditebak. Bangun dari RANGKA (rangka tulang) lalu bentuk kulit di atasnya, supaya proporsi dan pose konsisten dan ujung jari tepat di pusat tombol.

A1. Data rangka: src/components/mockups/hand/handRig.ts
- Satuan = u keyboard (1u = 1 tombol, sama seperti keyboardLayout.ts), sehingga tangan dan keyboard berbagi sistem koordinat SVG yang sama.
- Pergelangan (wrist) + 5 rantai jari. Tiap jari: titik pangkal (MCP) relatif terhadap pergelangan, panjang 3 ruas (proksimal:tengah:ujung ≈ 1 : 0,62 : 0,48), lebar tiap sendi. Ibu jari: CMC, MCP, IP.
- Skala tangan: panjang jari tengah dari MCP ke ujung ≈ 1,9u (tangan dewasa vs keycap 18 mm sebagai acuan; sesuaikan bila screenshot terlihat terlalu besar).

A2. Pose = data, bukan path
- Pose = { wrist: {x,y,rot}, fingers: { [id]: { target?: KeyId, curl: 0..1, spread: derajat } } }.
- Jari dengan target: IK 2D sederhana (2–3 ruas, analitik atau CCD ≤ 10 iterasi) agar ujung jari mendarat di titik kontak tombol (lihat A5). Jari tanpa target: curl menentukan sudut ruas (tekuk), digambar memendek (foreshortening: kalikan panjang ruas yang menekuk dengan cos sudut tekuk, min 0,35).
- Pose wajib (dari §3.3): rest (tangan istirahat di bawah keyboard), redactsnap (⇧ kelingking, ⌘ ibu jari, X jari manis; telunjuk dan tengah menekuk ringan), builtin (⇧ kelingking, ⌘ ibu jari, telunjuk merentang ke 4, pergelangan naik ≤ 1 baris dan berputar sedikit), recall (⌥ dan ⌘ + X, §3.6).
- Animasi: interpolasi antar pose pada parameter rangka (posisi pergelangan, sudut tiap sendi), BUKAN pada path SVG. Pakai motion value + spring dari motion.ts; path dibangun ulang per frame dari sudut (murah: ±20 titik per jari). Urutan jari mendarat sesuai §3.5.

A3. Kulit: src/components/mockups/hand/handShape.ts
- Tiap jari = garis tengah melalui sendi → outline dari offset kiri/kanan dengan lebar yang mengecil, dihaluskan Catmull-Rom → path tertutup; ujung jari setengah lingkaran sedikit memipih.
- Telapak = path halus melalui MCP keempat jari, sisi kelingking (hipotenar), pangkal ibu jari (tenar), dan pergelangan. Telapak menyatu dengan jari tanpa sambungan terlihat: gambar semua bentuk dengan fill sama tanpa stroke dalam satu <g>, lalu buat outline gabungan dengan teknik "stroke di belakang": render grup yang sama sekali lagi DI BELAKANG dengan stroke 1–1,25 px warna kulit gelap, sehingga hanya siluet luar yang punya garis tepi.
- Detail (semua tipis dan halus, opacity rendah): kuku (rounded rect di ruas ujung, sedikit lebih terang, tepi bebas lebih putih), lipatan ruas (2 garis pendek melengkung pada sendi tengah jari terentang), buku jari (sorotan elips kecil di MCP), ibu jari dengan bantalan tenar.
- Lengan baju: manset sederhana di pergelangan (bentuk trapesium membulat dengan lipatan 1–2 garis), memanjang keluar tepi bawah panel.

A4. Shading dan bayangan (tetap ringan)
- Isi kulit: linearGradient searah punggung tangan + satu radialGradient sorotan di buku jari. Maks 3 gradien per tangan, didefinisikan sekali di <defs> dengan id unik (useId) karena ada 2 panel.
- Bayangan jatuh: salinan siluet tangan, fill hitam opacity 0,12–0,18, translate (0,08u, 0,12u), filter feGaussianBlur stdDeviation kecil; digambar di atas keyboard dan di bawah tangan. Saat jari menekan, bayangan ujung jari itu mengecil/mendekat (offset → 0,03u). Jangan memakai filter blur pada tangan itu sendiri.
- Tidak ada opacity < 1 pada tangan (tangan semi-transparan terlihat seperti hantu). Keterbacaan tombol diselesaikan lewat A5, bukan transparansi.

A5. Tombol yang ditekan harus terbaca
- Titik kontak: ujung jari mendarat di bagian BAWAH tombol (≈ 30–35% dari tepi bawah keycap), bukan di tengah, sehingga label tombol (yang ada di setengah atas) tetap terlihat. Untuk ⌘/⇧ yang lebar, kontak di sisi bawah dekat tepi yang paling dekat dengan tangan. Ini sesuai cara mengetik nyata dan wajar secara visual.
- Lapisan (urutan z): keyboard → bayangan tangan → tangan → overlay tombol tertekan. Overlay = cincin/glow aksen di keliling keycap + label tombol yang digambar ulang di atas tangan (hanya untuk tombol yang sedang ditekan, opacity mengikuti nilai pressed). Hapus titik kontak biru di ujung jari.
- ReachLine tetap (dihitung dari geometri), digambar di lapisan overlay, dari pusat tombol ke pusat tombol, tidak melewati label lain bila bisa (tekuk/offset ringan bila perlu).
- Pastikan chip "≈ 1 key apart"/"≈ 4.1 keys apart" tidak menutupi tombol yang ditekan dan tidak menutupi ujung jari.

A6. Kamera dan komposisi
- Panel kiri: tangan masuk dari kiri-bawah, pergelangan diputar ±20–30° (jari menunjuk ke kanan-atas), seperti tangan kiri yang beristirahat di keyboard laptop.
- Panel kanan (⇧⌘4): pergelangan naik dan berputar sedikit lebih tegak, telunjuk merentang (ruas lurus, celah besar ke jari tengah) untuk memperlihatkan "meraih" — itulah inti pesannya. Jangan memanjangkan jari dengan scaleY (terlihat seperti karet); jangkauan berasal dari gerakan pergelangan + IK.
- Tangan ikut transform rotateX keyboard (satu grup), jadi selalu sejajar dengan tombol.

A7. Performa
- Hand.tsx tetap Client Component, tanpa dependensi baru. Perhitungan IK dan path hanya saat nilai berubah (useTransform / useMotionValueEvent → set atribut d), bukan re-render React per frame.
- Ukuran tambahan JS untuk tangan ≤ 10 KB gzip. Tidak ada long task > 50 ms saat scroll (Performance panel). Loop berhenti di luar viewport (sudah diatur §3.5).
- Reduced motion: gambar statis pose redactsnap dan builtin (komponen yang sama, tanpa animasi).

OPSI B: THREE.JS (HANYA BILA OPSI: B)
- Wajib izin dependensi: tambahkan hanya `three` (tanpa @react-three/fiber/drei kecuali alvin setuju) — tulis izinnya di CLAUDE.md §5 sebelum npm install.
- Model: JANGAN mengunduh model dari internet sendiri. Minta alvin menaruh file GLB tangan kiri ber-rig (lisensi CC0 atau CC-BY dengan atribusi, cek lisensi sebelum dipakai) di public/models/hand-left.glb, plus sumber + lisensinya. Kompres (gltf-transform/meshopt atau draco) ≤ 600 KB. Tulis atribusi di footer bila CC-BY.
- Lazy: dynamic import three + GLTFLoader hanya saat ShortcutScene ≥ 200 px dari viewport (IntersectionObserver) DAN perangkat bukan prefers-reduced-motion DAN WebGL2 tersedia. Sebelum siap dan sebagai fallback: render pose statis (PNG/WebP ≤ 60 KB per panel, di-render dari scene yang sama) atau Opsi A. JS first-load halaman tetap ≤ 180 KB gzip; three tidak boleh masuk chunk awal (cek output build).
- Satu WebGLRenderer bersama untuk dua panel (scissor/viewport) atau dua kanvas kecil dengan devicePixelRatio maks 2; antialias; lampu: hemisphere + directional lembut; material kulit MeshStandardMaterial roughness 0,6–0,7 dengan sedikit warna subsurface-palsu (emissive sangat rendah) — jangan pakai SSS mahal.
- Pose: putar tulang rig per pose (tabel sudut di handPoses3d.ts) + IK sederhana untuk ujung jari ke posisi tombol 3D (keyboard digambar ulang sebagai geometri kotak dari keyboardLayout.ts dalam satuan u yang sama, ATAU kamera ortografis yang disejajarkan pas dengan keyboard SVG — pilih satu dan jelaskan).
- Aturan A5 (tombol tertekan terbaca) dan V1–V8 tetap berlaku.
- Render hanya saat animasi berjalan (render on demand), berhenti di luar viewport. Ukur: tidak ada long task > 50 ms saat scroll di MacBook, Lighthouse mobile Performance tetap ≥ 95.

FASE (kerjakan satu per satu; setelah tiap fase: npm run lint, npm run typecheck, npm run build, lalu screenshot)

F1. Hand lab (tanpa mengubah situs)
- Halaman pengembangan src/app/dev/hand-lab/page.tsx yang tidak ikut export produksi (hapus sebelum F4, atau jaga dengan pengecekan NODE_ENV dan pastikan tidak ada di out/). Tampilkan grid: 4 pose (rest, redactsnap, builtin, recall) × 2 ukuran panel (360 px dan 560 px), di atas MacKeyboard asli, plus satu tampilan rangka (garis tulang + titik sendi) untuk tiap pose.
- Screenshot otomatis tanpa dependensi baru, dari server dev yang berjalan:
  "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome" --headless=new --hide-scrollbars --force-device-scale-factor=2 --window-size=1400,1800 --screenshot=/tmp/hand-lab.png http://localhost:3000/dev/hand-lab
  (Bila Chrome tidak ada, minta alvin membuat screenshot Safari.) Lihat file PNG-nya sendiri, nilai terhadap V1–V8, perbaiki, ulangi maks 4 kali.
- BERHENTI: tunjukkan screenshot pose rest + redactsnap + builtin dan daftar V1–V8 (lolos/gagal + alasan). Tunggu persetujuan alvin atas BENTUK tangan sebelum lanjut.

F2. Pose dan animasi di lab
- Tambahkan kontrol slider p (0–1) dan tombol putar loop di hand-lab. Screenshot di p = 0,05; 0,15; 0,25; 0,35 untuk kedua panel. Cek: jari mendarat berurutan ⇧ → ⌘ → X; tidak ada jari yang menembus/melompat; tidak ada frame di mana tombol tertekan tertutup.
- BERHENTI: kirim 8 screenshot + catatan. Tunggu persetujuan.

F3. Integrasi ke ShortcutScene dan Recall
- Ganti Hand lama, hapus titik kontak lama, terapkan urutan lapisan A5, sesuaikan posisi chip jarak. Pertahankan ReachLine (angka tetap dari fungsi), caption, loop, Pause/Replay, reduced motion, interaksi klik keycap.
- Screenshot halaman nyata pada 1440 px dan 390 px (mobile, panel bertumpuk), di p akhir fase tekan, kedua panel, + scene Recall.
- BERHENTI: kirim screenshot + V1–V8 + angka ukuran First Load JS dari output build (sebelum vs sesudah). Tunggu persetujuan.

F4. Bersih-bersih
- Hapus hand-lab (atau pastikan tidak ada di out/), hapus kode tangan lama yang tidak terpakai, perbarui WEB-ANIMATION-PROMPT.md §3.2 (Hand.tsx sekarang berbasis rangka) dan README bila perlu. Jalankan grep klaim terlarang (§6 WEB-ANIMATION-PROMPT). Laporkan ringkas apa yang berubah.

BERHENTI DAN TANYA bila: butuh dependensi baru (Opsi A tidak boleh), hasil V1 masih gagal setelah 4 iterasi di F1 (kirim screenshot terbaik dan jelaskan apa yang kurang, jangan terus menebak), fakta di prompt ini bertentangan dengan CLAUDE.md, atau DoD gagal 2 kali.

DEFINITION OF DONE
- [ ] V1–V8 lolos di screenshot 1440 px dan 390 px, disetujui alvin.
- [ ] Tidak ada tombol tertekan yang tertutup di frame mana pun (dicek di F2).
- [ ] Tanpa dependensi baru (Opsi A) / three lazy dan di luar chunk awal (Opsi B).
- [ ] First Load JS / ≤ 180 KB gzip; out/ ≤ 2 MB; tidak ada long task > 50 ms saat scroll.
- [ ] Reduced motion menampilkan pose statis yang sama bagusnya.
- [ ] lint, typecheck, build lolos; grep klaim terlarang bersih.
```
