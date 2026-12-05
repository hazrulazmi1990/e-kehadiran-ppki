-- e-Kehadiran PPKI V2.8: disiplin/masalah/sakit murid dan guru keluar (tugas rasmi)
alter table public.laporan_guru_harian
  add column if not exists isu_murid jsonb not null default '[]'::jsonb
    check (jsonb_typeof(isu_murid) = 'array' and jsonb_array_length(isu_murid) <= 30 and octet_length(isu_murid::text) <= 8000),
  add column if not exists guru_keluar text not null default '' check (char_length(guru_keluar) <= 1000);
