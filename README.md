# e-Kehadiran PPKI — SMK Redang Panjang

Sistem kehadiran murid Program Pendidikan Khas Integrasi (PPKI). Status semasa: **kajian rintis 2026** (bukan rekod rasmi).

## Fail utama
| Fail | Fungsi |
|---|---|
| `app.html` | Aplikasi terkini (V2.7.16) |
| `index.html` | Pautan utama — terus membuka `app.html` |
| `pwa-sw.js`, `e_kehadiran_manifest.webmanifest`, `pwa-icon.svg` | Membolehkan aplikasi dipasang di telefon |
| `arkib/` | Versi lama (V1.6 – V2.7.15) untuk rujukan sahaja |

## Ciri utama
- Ambil kehadiran harian murid (data disimpan dalam Supabase)
- Jadual guru bertugas mingguan (import jadual)
- Laporan harian, mingguan dan bulanan, cetak A4
- Mod sesi: Ujian, Rintis 2026, persediaan Rasmi 2027
- Panduan rintis dan log audit

## Pasang di telefon
1. Buka pautan aplikasi dalam Chrome (Android) atau Safari (iPhone).
2. Pilih **Tambah ke Skrin Utama** / **Install app**.

## Nota keselamatan
Service worker hanya menyimpan fail aplikasi. Data murid dan permintaan Supabase tidak disimpan dalam cache peranti.
