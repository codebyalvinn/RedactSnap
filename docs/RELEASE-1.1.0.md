# Rilis 1.1.0 (H6S5, 2026-12-17)

Status: **terbit 2026-12-17** di GitHub Releases (tag `v1.1.0`) dan tersambung ke tombol Download di situs, atas izin alvin. Smoke test alvin masih berjalan.

| | |
|---|---|
| File | `build/RedactSnap-1.1.0.dmg` (2,9 MB, tidak di-commit) |
| SHA-256 | `76ddf43cd1f698b847edd3f13210f0421eb85fa67f7c3cb91ed1d59dbd745c24` |
| Versi | 1.1.0 (build 2), macOS 13+, `x86_64 arm64` |
| Tanda tangan | Ad-hoc, hardened runtime, entitlements kosong, tanpa `Authority` dan tanpa Team ID |
| `spctl` (DMG dan app) | **rejected**, seperti yang diharapkan: belum dinotarisasi, menunggu Developer ID (langkah: CLAUDE.md §4) |
| Simbol crash | `build/dSYM-1.1.0/` (simpan; hanya cocok dengan DMG ini) |

Membangun ulang menghasilkan SHA-256 lain. Bila DMG dibangun ulang, perbarui tabel ini dan nilai di web.

## Angka

| Pemeriksaan | Hasil | Diukur pada |
|---|---|---|
| Test | 247 lulus, 0 gagal; 0 warning kode | 1.1.0, 2026-12-17 |
| App dari DMG, arm64, 25 dtk setelah launch | 35 MB, 0 leak, 0 koneksi | 1.1.0, 2026-12-17 |
| App dari DMG, x86_64 lewat Rosetta, 25 dtk setelah launch | 32 MB, 0 leak, 0 koneksi | 1.1.0, 2026-12-17 |
| Path, email, atau Team ID di binary | 0 (sebelumnya path `/Users/<nama>` ikut lewat tabel simbol) | 1.1.0, 2026-12-17 |
| RAM idle setelah pemakaian | 34 MB, halaman padat 40 MB, setelah editor + picker + zoom 41 MB | H6S3, kode sama |
| Puncak editor | 167 MB (batas 180) | H6S3, kode sama |
| Latensi median 1440×900 pt | 376 ms | H6S2, **sebelum** polish H6S3 |
| Leaks 5 menit (12 redaksi, 20× buka-crop-Done) | 0 leak | H6S2, **sebelum** polish H6S3 |

Kode app tidak berubah sejak H6S3; sesi ini hanya mengubah `project.yml` (versi, tanda tangan, pemotongan simbol).

## Memperbarui ke versi berikutnya

Diuji dengan dua program kecil ber-tanda tangan ad-hoc dan item Keychain uji: build kedua **tidak bisa** membaca item buatan build pertama tanpa dialog kata sandi macOS (`errSecAuthFailed` saat dialog dimatikan). Identitas ad-hoc adalah hash build itu sendiri, jadi setiap versi dianggap app lain.

Dampak untuk pengguna yang kelak memperbarui 1.1.0:
- macOS kemungkinan meminta izin Screen Recording lagi (belum diuji).
- macOS menampilkan dialog akses kunci `com.redactsnap.app.snap-clipboard`. Dengan **Always Allow**, riwayat jalan terus. Bila ditolak, riwayat tidak terbaca dan snap baru tidak tersimpan.
- Trial dan lisensi tidak terdampak: disimpan di UserDefaults, bukan Keychain.

Penyelesaian yang pasti: Developer ID. Sertifikat buatan sendiri dengan nama "RedactSnap" belum diuji.

## Smoke test alvin (akun macOS baru atau Mac lain)

Unduh DMG lewat browser, bukan menyalin filenya, supaya Gatekeeper ikut teruji.

- [ ] Seret ke Applications, buka, ditolak, lalu System Settings › Privacy & Security › Open Anyway
- [ ] `⌘⇧X` → modal izin → beri izin → Restart → redaksi → `⌘V` di app lain
- [ ] Drag pratinjau ke Finder dan Slack
- [ ] Klik ikon menu bar: snap muncul di shelf; `⌥⌘X` membuka Recall
- [ ] Editor (`E`): crop, Pixelate, Copy Text, Done
- [ ] Aktivasi dengan license key asli → "Licensed ✓" → bertahan setelah app dibuka ulang

## Unduhan di web

URL dan SHA-256 ada di `../web/src/lib/site.ts`. Bila DMG diganti, ubah keduanya bersamaan.

## Utang yang masih terbuka

- Notarisasi (butuh Apple Developer Program).
- Leaks 5 menit dan latensi belum diulang setelah H6S3: ujinya menggerakkan mouse, dan Mac sedang dipakai.
- `nettop` selama satu sesi editor penuh; sejauh ini hanya saat launch (0 koneksi).
- Aktivasi lisensi produksi dengan key asli.
- Multi-monitor, layar non-Retina, macOS 13 (fallback `SCStream`), Mac Intel nyata, VoiceOver dan Reduce Motion secara langsung.
