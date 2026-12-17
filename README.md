# e-Bertugas PPKI

**Sistem Pengurusan Kehadiran dan Laporan Guru Bertugas Program Pendidikan Khas Integrasi** — SMK Redang Panjang.

(Sebelum V2.8 dikenali sebagai *e-Kehadiran PPKI*.)


Sistem kehadiran murid Program Pendidikan Khas Integrasi (PPKI). Status semasa: **persediaan sesi 2027** (data ujian dan rintis 2026 bukan rekod rasmi).

## Fail utama
| Fail | Fungsi |
|---|---|
| `app.html` | Aplikasi rasmi semasa (V2.8.2) |
| `app-v2-8.html` | Salinan ujian V2.8 — untuk menguji perubahan baharu sebelum masuk `app.html` |
| `index.html` | Pautan utama — terus membuka `app.html` |
| `pwa-sw.js`, `e_kehadiran_manifest.webmanifest`, `pwa-icon.svg` | Membolehkan aplikasi dipasang di telefon |
| `arkib/` | Versi lama (V1.6 – V2.7.16) untuk rujukan sahaja |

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

## V2.8
- Kehadiran Guru & PPM: diisi oleh guru bertugas / guru zikir minggu itu atau ADMIN; status Hadir, MC, CRK, Kursus, Cuti, Urusan rasmi, Tidak hadir; disimpan dengan audit.
- Pilihan sumber data (Ujian / Rintis / Rasmi) kekal apabila aplikasi dibuka semula.
- Simpanan disekat jika data sesi atau tarikh belum disahkan, atau tiada internet.
- Amaran jelas jika internet terputus atau simpanan gagal.
- SQL pangkalan data: `supabase/migrations/`.
