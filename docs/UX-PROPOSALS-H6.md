# Usulan UX H6S3

**Status 2026-12-16:** U1, U2, U5, U6 disetujui alvin dan dikerjakan. U3 dan U4 ditunda sampai setelah 1.1.0. Tangkapan: `build/previews/<mode>/` (tidak di-commit).

| # | Masalah | Bukti | Usulan | Usaha | Risiko |
|---|---|---|---|---|---|
| U1 | Biru merek kurang kontras untuk teks: target 4,5:1 | Putih di `#3C85E2` 3,72:1; biru di `#FBFBFD` 3,60:1; mode gelap putih di `#5B9BF0` 2,84:1 (`light/license.png`, `dark/permission.png`) | Pakai `#2F6FC6` untuk teks biru dan tombol utama mode terang (4,99:1 di putih, 4,83:1 di `#FBFBFD`), dan untuk isian tombol mode gelap. Aksen lain tetap | S | Warna yang sudah disetujui berubah; web perlu disamakan |
| U2 | Teks error merah 3,57:1 dan oranye 2,31:1 di putih | `light/license-error.png` | Teks error warna biasa, hanya ikonnya berwarna | S | Error sedikit kurang mencolok |
| U3 | Kotak OCR dan item di editor tidak bisa dipilih lewat keyboard atau VoiceOver | Kanvas hanya satu gambar bagi VoiceOver. Di HUD kotak bisa di-toggle | Kotak menjadi tombol VoiceOver di dalam kanvas, seperti di HUD | M | Navigasi VoiceOver lebih panjang pada halaman padat |
| U4 | Guide menutupi sebagian shelf di layar 1440 pt | `light/shelf-guide*.png`: Guide x 695–1035, shelf x 495–1035 | Saat tidak muat di kanan, taruh Guide di bawah shelf | M | Guide setinggi 675 pt tidak muat di bawah shelf pada layar pendek |
| U5 | Status "0 notes" di editor, sedangkan di tempat lain istilahnya anotasi | `light/editor-live.png` | Ganti "notes" menjadi "annotations" | S | Tidak ada |
| U6 | Snap hasil jalur OCR gagal tercatat dari app "Unknown" | Uji nyata: kartu "1 redacted, Unknown" | Teruskan nama app sumber ke editor | S | Tidak ada |

Rekomendasi: U1, U2, U5, U6 sebelum rilis 1.1.0. U3 dan U4 setelahnya.
