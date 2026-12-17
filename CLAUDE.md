# e-Bertugas PPKI — panduan untuk Claude Code

Sistem kehadiran murid dan laporan guru bertugas untuk Program Pendidikan Khas Integrasi (PPKI),
SMK Redang Panjang. Pemilik: Cikgu Hazrul (ADMIN). Balas dalam **Bahasa Melayu, ringkas** —
pengguna kerap guna telefon.

## Seni bina

- **Satu fail HTML (PWA)**, tiada build step. Dihoskan GitHub Pages:
  https://hazrulazmi1990.github.io/e-kehadiran-ppki/
  - `app.html` — versi **rasmi** (V2.8.2). Jangan ubah kecuali diminta.
  - `app-v2-8.html` — salinan **ujian** V2.8, tempat semua kerja baharu sebelum masuk `app.html`.
  - `index.html`, `e_kehadiran_manifest.webmanifest`, `pwa-sw.js`, `pwa-icon.svg` — PWA.
  - `pustaka/` — salinan `supabase-js` versi tetap (MIT) untuk `app.html` dan `app-v2-8.html`. Jangan guna CDN; CSP menyekat skrip luar. Jika versi ditukar, kemas kini juga `pwa-sw.js`.
  - Versi lama (`arkib/`) sudah dibuang daripada laman awam; salinannya dalam sejarah git, commit `99e3d8f`. Jangan letak semula versi lama dalam repo.
- **Backend: Supabase** (Postgres 17, pelan percuma), projek `umagwcxfnhuynkqbwpbg`.
  Kunci dalam HTML ialah kunci *publishable* (awam) — bukan rahsia.
- `supabase/migrations/` — salinan migrasi V2.8 (rujukan; sudah diterapkan).
- `.github/workflows/supabase-kekal-aktif.yml` — panggil `ping()` setiap 2 hari supaya Supabase tidak dijeda.

## Keselamatan (jangan dilemahkan)

- RLS aktif. Peranan `authenticated` hanya ada **SELECT** pada `kehadiran`.
- Semua tulisan melalui RPC SECURITY DEFINER:
  - `simpan_kehadiran_v272(...)` — kehadiran murid. Dibenarkan: ADMIN, peranan **PENCATAT** aktif,
    atau guru bertugas/zikir dalam `tugasan_guru` bagi tarikh itu. Sesi mesti UJIAN/AKTIF, tarikh mesti
    hari SEKOLAH dalam `kalendar_persekolahan`, murid mesti ada `penempatan_sesi`. Hanya ADMIN boleh kosongkan rekod.
  - `simpan_kehadiran_kakitangan(...)` — kehadiran Guru & PPM (ADMIN / bertugas / zikir sahaja).
- Fungsi pembantu: `is_admin()`, `is_guru_aktif()`.
- `guru.peranan` ∈ ADMIN, GURU, PENCATAT. PENCATAT (PPM sandaran) hanya boleh tanda kehadiran murid;
  pencetus `tugasan_bukan_pencatat` menghalang PENCATAT dijadualkan sebagai guru bertugas/zikir.
- Pencetus audit: `audit_kehadiran`, `audit_kehadiran_kakitangan`.

## Jadual utama

`kelas`, `murid`, `guru`, `kakitangan`, `kehadiran`, `kehadiran_kakitangan`, `tugasan_guru`,
`sesi_persekolahan` (2026 UJIAN, 2027/2028 PERSEDIAAN), `penempatan_sesi`, `kalendar_persekolahan`,
`minggu_akademik_kpm`, `laporan_guru_harian`, `laporan_berkala`, `tetapan_pengetua`, `audit_*`.
Skema sandaran (tiada akses awam): `sandaran_20261205`, `sandaran_20261208`, `sandaran_20261215`,
`sandaran_20261217`.

## Peraturan kerja (WAJIB)

1. **Tanya dengan jelas sebelum merge mana-mana PR.** Kerja di cabang sendiri, buka PR, tunggu "ya".
2. **Repo ini AWAM.** Jangan sekali-kali letak nama murid, nama guru atau emel dalam repo
   (kod, migrasi, ujian, README). Data sebenar hanya dalam Supabase.
3. **Sandaran dulu** (skema `sandaran_YYYYMMDD`) sebelum sebarang pemadaman atau perubahan data besar.
4. Jangan ubah `app.html` rasmi; uji dalam `app-v2-8.html` dulu.
5. Uji perubahan RLS/RPC dengan impersonasi dalam transaksi yang digulung semula
   (`set local role authenticated` + `request.jwt.claims`), kemudian pastikan tiada kesan tertinggal.
6. Uji UI dengan Playwright + Supabase tiruan untuk peranan ADMIN, GURU, BERTUGAS dan PENCATAT.

## Status (17/12/2026)

Siap: V2.8 (kehadiran Guru & PPM, kepala surat rasmi, laporan harian/mingguan/bulanan + lampiran,
dashboard, hub ADMIN, sandaran, kongsi WhatsApp ke kumpulan waris, peranan PENCATAT).
Data ujian 2026 sudah dibersihkan (15/12).

Siap untuk sesi 2027 (17/12):
- V2.8 ialah app rasmi; sandaran V2.7.16 dalam sejarah git: `git show 99e3d8f:arkib/app_v2_7_16_sandaran_2026-12-17.html`.
  Amaran "BUKAN REKOD RASMI" ikut sumber data, dan app terus dibuka pada senarai rasmi apabila sesi 2027 AKTIF.
- `kalendar_persekolahan` 2027 disahkan dengan senarai cuti Perak: 199 hari SEKOLAH, 166 CUTI.
  Cuti peristiwa sekolah belum dimasukkan.
- Laporan ujian bertarikh 04/01/2027 dipadam (sandaran dalam `sandaran_20261217`).

Belum siap — persediaan sesi 2027 (mula 04/01/2027):
1. Penempatan murid 2027 — cikgu sedang isi Sheet "Penempatan Murid PPKI 2027"; kemudian import ke
   `penempatan_sesi` (sesi 2027) dan buang murid/kelas ujian. Sudah ada satu penempatan 2027 — semak sama ada
   ia murid ujian.
2. Nama Pengetua 2027 dalam `tetapan_pengetua`.
3. Uji V2.8 rasmi dengan Supabase sebenar untuk semua peranan (setakat ini hanya Supabase tiruan).
4. Tukar sesi 2027 kepada AKTIF sebelum 04/01/2027, selepas ujian lulus.

## Jika folder ini belum disambung ke git

Folder ini mungkin salinan tanpa `.git`. Untuk sambung ke repo GitHub tanpa menimpa fail:

```
git init
git remote add origin https://github.com/hazrulazmi1990/e-kehadiran-ppki
git fetch origin main
git reset --mixed origin/main
```
