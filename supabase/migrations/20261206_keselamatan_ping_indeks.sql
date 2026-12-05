-- Fungsi ping (projek kekal aktif), ketatkan fungsi peranan, indeks kunci asing
create or replace function public.ping() returns text language sql stable set search_path to '' as $$ select 'ok'::text $$;
revoke all on function public.ping() from public;
grant execute on function public.ping() to anon, authenticated;
revoke execute on function public.is_admin() from public, anon;
revoke execute on function public.is_guru_aktif() from public, anon;
grant execute on function public.is_admin() to authenticated;
grant execute on function public.is_guru_aktif() to authenticated;
create index if not exists idx_audit_kehadiran_diubah_oleh on public.audit_kehadiran(diubah_oleh);
create index if not exists idx_kehadiran_direkod_oleh on public.kehadiran(direkod_oleh);
create index if not exists idx_kehadiran_kelas_id on public.kehadiran(kelas_id);
create index if not exists idx_kk_direkod_oleh on public.kehadiran_kakitangan(direkod_oleh);
create index if not exists idx_laporan_berkala_disediakan on public.laporan_berkala(disediakan_oleh_id);
create index if not exists idx_laporan_berkala_disemak on public.laporan_berkala(disemak_oleh_id);
create index if not exists idx_murid_kelas_id on public.murid(kelas_id);
create index if not exists idx_penempatan_kelas_id on public.penempatan_sesi(kelas_id);
create index if not exists idx_penempatan_murid_id on public.penempatan_sesi(murid_id);
create index if not exists idx_tugasan_bertugas on public.tugasan_guru(guru_bertugas_id);
create index if not exists idx_tugasan_zikir on public.tugasan_guru(guru_zikir_id);
