# Efisiensi H6S2

2026-12-16 · Release-uji arm64, layar 1440×900 pt @2x 60 Hz, instance uji terpisah, pemicu lewat menu. "Ringan" = 4 temuan, "padat" = 144 temuan (144 baris). Metode sama dengan `docs/AUDIT-H6.md` §4.

## Hasil akhir
| Metrik | Fase 0 | Fase 2 | Target | |
|---|---|---|---|---|
| RAM idle, 12 redaksi ringan | 45 MB | **37–39 MB** | ≤ 45 | ✅ |
| RAM idle, 12 redaksi padat | 69 MB | **48 MB** | < 50 | ✅ |
| RAM idle, + 10× editor | 48 MB | **42–43 MB** | ≤ 45 | ✅ |
| RAM idle, + color picker + zoom | 48 MB | **42–43 MB** | ≤ 45 | ✅ |
| Puncak editor (OCR alat teks) | 221 MB | **166–169 MB** | ≤ 180 | ✅ |
| Puncak 12 capture padat | 358 MB | **140 MB** | – | |
| Latensi median (p90) 400×300 pt | 307 (349) ms | **258 (268) ms** | – | |
| Latensi median (p90) 1440×900 pt ringan | 538 (647) ms | **376 (398) ms** | < 500 | ✅ |
| Latensi median (p90) 1440×900 pt padat | 1848 (1989) ms | **1617 (1628) ms** | < 1000 | ❌ |
| CPU idle, riwayat terisi | 0,0% (30 dtk) | 0,0%, 0 wakeup (45 dtk) | 0,0% | ✅ |
| Leak, skenario 5 menit | – | **0** | 0 | ✅ |
| Hitch > 1 frame | belum diukur | 7 dari ±20 buka/tutup shelf | 0 | ❌ |

## Perubahan
| Perubahan | Efek terukur | Commit |
|---|---|---|
| Blur dirender per kotak, bukan satu graf Core Image berantai | Benchmark: 41 → 15 ms (ringan), sisa RAM setelah 12 render padat +16 → +1 MB. Selisih hasil: maks 1 tingkat warna pada < 0,01% nilai piksel | ac44404 |
| PNG dan TIFF dikodekan bersamaan | Benchmark: 166 → 128 ms (ringan), 328 → 227 ms (padat) | ac44404 |
| Kedua perubahan di atas, di app | RAM ringan 45 → 43 MB, padat 69 → 62 MB | ac44404 |
| Overlay HUD: dua jalur garis, bukan satu tombol per baris teks | Tanpa overlay sama sekali: 62 → 56 MB (batas atas hematnya). Tombol VoiceOver tetap ada dan diuji | ac44404 |
| `MallocSpaceEfficient=1` di `LSEnvironment` | Padat 67 → 50 MB, latensi tidak naik | ac44404 |
| Overlay + malloc digabung | Ringan 38 MB, padat 48 MB | ac44404 |
| Timer kedaluwarsa sekali jalan (dulu tiap 30 dtk), diperiksa lagi saat Mac bangun atau jam diubah | Tanpa timer saat riwayat kosong | 2998888 |
| Potret shelf dilepas saat riwayat berubah selagi shelf tertutup | Privasi; ±100 KB menurut komentar kode | 2998888 |
| Pengamat ukuran HUD dilepas bersama panelnya | Tidak diukur | 2998888 |

Ditemukan sambil jalan (f2aa015): unit test memakai preferensi dan folder riwayat asli pengguna. Sekarang terpisah (suite `RedactSnapTests`), dijaga satu test.

## Yang tidak tercapai
- **Halaman padat < 1 dtk.** Vision saja butuh ±1150 ms untuk 144 baris (benchmark). Pola + kotak hanya 14 ms. Menurunkannya berarti OCR mode cepat atau memecah gambar, yang dapat mengurangi akurasi deteksi; tidak dilakukan.
- **Hitch.** Template Animation Hitches, 10× buka-tutup shelf, ±28 dtk: 46 hitch, 39 × 16,7 ms, 6 × 33,3 ms, 1 × 50 ms. Instruments ikut membebani app, dan tidak ada angka Fase 0 sebagai pembanding. Beberapa diberi label "expensive app update". Layar 120 Hz tidak tersedia. HUD dan Recall belum diukur.

## Catatan pengukuran
- Skenario leak: 12 redaksi + 20× buka-crop-Done + 10× shelf + 10× Recall, semuanya berhasil, total 300 dtk; diperiksa dengan `leaks`. Template Leaks Instruments tidak dipakai: app tidak merespons skrip selama alat itu menempel, dua percobaan gagal.
- Satu dari tiga run editor hanya membuka 8 dari 10 editor; penyebabnya tidak diketahui. Run berikutnya 10/10, 10/10, dan 20/20.
- Zoom di skenario ini tidak terbaca persennya; uji serupa di Fase 0 mencapai 229%, bukan 400%.
- `LSEnvironment` hanya berlaku bila app dibuka lewat Finder/`open`/Login Items, bukan dari Terminal.
