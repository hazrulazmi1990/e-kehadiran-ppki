# e-Bertugas PPKI — panduan untuk Claude Code

Sistem kehadiran murid dan laporan guru bertugas untuk Program Pendidikan Khas Integrasi (PPKI),
SMK Redang Panjang. Pemilik: Cikgu Hazrul (ADMIN). Balas dalam **Bahasa Melayu, ringkas** —
pengguna kerap guna telefon.

## Seni bina

- **Satu fail HTML (PWA)**, tiada build step. Dihoskan GitHub Pages:
  https://hazrulazmi1990.github.io/e-kehadiran-ppki/
  - `app.html` — versi **rasmi** (V2.7.16). Jangan ubah kecuali diminta.
  - `app-v2-8.html` — versi **V2.8.0 (ujian rintis)**, tempat semua kerja baharu.
  - `index.html`, `e_kehadiran_manifest.webmanifest`, `pwa-sw.js`, `pwa-icon.svg` — PWA.
  - `arkib/` — versi lama (nama guru diganti GURU A–F).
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
Skema sandaran (tiada akses awam): `sandaran_20261205`, `sandaran_20261208`, `sandaran_20261215`.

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

Belum siap — persediaan sesi 2027 (mula 04/01/2027):
1. Penempatan murid 2027 — cikgu sedang isi Sheet "Penempatan Murid PPKI 2027"; kemudian import ke
   `penempatan_sesi` (sesi 2027) dan buang murid/kelas ujian.
2. Nama Pengetua 2027 dalam `tetapan_pengetua`.
3. Sahkan 207 tarikh bertanda "semak" dalam `kalendar_persekolahan` 2027 dengan takwim Perak.
4. Jadikan V2.8 app rasmi: sandaran `app.html`, salin V2.8, buang label "UJIAN RINTIS", tukar nama manifest ke e-Bertugas PPKI.
5. Tukar sesi 2027 kepada AKTIF sebelum 04/01/2027.
6. Satu `laporan_guru_harian` bertarikh 04/01/2027 mungkin rekod ujian — tanya sebelum padam.

## Jika folder ini belum disambung ke git

Folder ini mungkin salinan tanpa `.git`. Untuk sambung ke repo GitHub tanpa menimpa fail:

```
git init
git remote add origin https://github.com/hazrulazmi1990/e-kehadiran-ppki
git fetch origin main
git reset --mixed origin/main
git checkout -- arkib
```
