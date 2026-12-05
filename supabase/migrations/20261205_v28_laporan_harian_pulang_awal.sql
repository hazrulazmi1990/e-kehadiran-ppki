-- e-Kehadiran PPKI V2.8: ruang guru / murid pulang awal dalam laporan harian
alter table public.laporan_guru_harian
  add column if not exists pulang_awal text not null default '' check (char_length(pulang_awal) <= 1000);
comment on column public.laporan_guru_harian.pulang_awal is 'V2.8: catatan guru / murid yang pulang awal';
