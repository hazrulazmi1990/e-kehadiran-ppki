-- e-Kehadiran PPKI V2.8: pengumuman / makluman dalam laporan harian
alter table public.laporan_guru_harian
  add column if not exists pengumuman text not null default '' check (char_length(pengumuman) <= 1000);
