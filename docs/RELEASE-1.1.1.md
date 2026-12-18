# Rilis 1.1.1 (2026-12-17)

Status: **terbit 2026-12-18** (GitHub Releases, tag `v1.1.1`, tombol Download di web), atas izin alvin. Dasar dan utang terbuka: `RELEASE-1.1.0.md`.

| | |
|---|---|
| File | `build/RedactSnap-1.1.1.dmg` |
| SHA-256 | `9e01f48eec63808f00c6d9dab659511b3b5a878cd47403ce7a3ecac6b1202702` |
| Versi | 1.1.1 (build 3), macOS 13+, `x86_64 arm64`, ad-hoc, tidak dinotarisasi |

## Perbaikan

Isi jendela Enter License Key mengambang naik turun dan saling menumpuk (laporan alvin). Penyebab: `GlassBackdrop` memakai `withAnimation(...repeatForever)` di `onAppear`, sehingga tata letak pertama jendela ikut dianimasikan tanpa henti. Animasi kini dibatasi ke semburat latar dan dimulai setelah tata letak awal. Latar yang sama dipakai modal izin dan editor; demo kecil di modal izin memakai pola serupa dan ikut diperbaiki.

Uji: jendela dibuka lewat `menu › Enter License Key…` di instance uji, 4 tangkapan selama ±8 dtk. Kode lama bergeser, kode baru diam. Mode `RS_PREVIEW` tidak menampilkan bug ini karena jendelanya dibuka langsung, bukan dari menu: uji jendela lewat menu asli.
