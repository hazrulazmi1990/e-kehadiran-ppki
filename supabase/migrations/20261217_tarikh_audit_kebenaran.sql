-- Pengukuhan selepas audit 17/12/2026. Tiada data sedia ada diubah atau dipadam.

-- 1) Kehadiran tidak boleh direkod untuk tarikh hadapan (waktu Malaysia).
--    Pencetus digunakan supaya semua laluan tulisan dilindungi. Pemadaman tidak terjejas.
create or replace function public.halang_tarikh_hadapan()
returns trigger language plpgsql set search_path to '' as $fn$
begin
  if new.tarikh > (now() at time zone 'Asia/Kuala_Lumpur')::date then
    raise exception 'Kehadiran tidak boleh direkod untuk tarikh hadapan.' using errcode = '22023';
  end if;
  return new;
end $fn$;

create trigger trg_halang_tarikh_hadapan before insert or update on public.kehadiran
  for each row execute function public.halang_tarikh_hadapan();
create trigger trg_halang_tarikh_hadapan before insert or update on public.kehadiran_kakitangan
  for each row execute function public.halang_tarikh_hadapan();

-- 2) Log audit perubahan bagi jadual pengurusan dan laporan. ADMIN boleh baca; tiada pengguna app boleh ubah.
create table public.audit_perubahan (
  id bigint generated always as identity primary key,
  jadual text not null,
  rekod_id text not null,
  tindakan text not null check (tindakan in ('INSERT','UPDATE','DELETE')),
  data_lama jsonb,
  data_baru jsonb,
  diubah_oleh uuid,
  masa_perubahan timestamptz not null default now()
);
create index audit_perubahan_rekod_idx on public.audit_perubahan (jadual, rekod_id, masa_perubahan desc);
alter table public.audit_perubahan enable row level security;
revoke all on public.audit_perubahan from public, anon, authenticated;
grant select on public.audit_perubahan to authenticated;
create policy audit_perubahan_admin_select on public.audit_perubahan
  for select to authenticated using ((select public.is_admin()));

create or replace function public.rekod_audit_perubahan()
returns trigger language plpgsql security definer set search_path to '' as $fn$
declare
  v_lama jsonb := case when tg_op <> 'INSERT' then to_jsonb(old) end;
  v_baru jsonb := case when tg_op <> 'DELETE' then to_jsonb(new) end;
  v_rujuk jsonb := coalesce(v_baru, v_lama);
  v_abai text[] := array['updated_at','updated_by','dikemas_kini_oleh'];
begin
  -- Simpanan tanpa perubahan sebenar tidak direkodkan.
  if tg_op = 'UPDATE' and (v_lama - v_abai) = (v_baru - v_abai) then
    return null;
  end if;
  insert into public.audit_perubahan (jadual, rekod_id, tindakan, data_lama, data_baru, diubah_oleh)
  values (tg_table_name,
          coalesce(v_rujuk->>'id', v_rujuk->>'tahun', concat_ws('/', v_rujuk->>'sesi', v_rujuk->>'tarikh')),
          tg_op, v_lama, v_baru, (select auth.uid()));
  return null;
end $fn$;
revoke all on function public.rekod_audit_perubahan() from public, anon, authenticated;
revoke all on function public.halang_tarikh_hadapan() from public, anon, authenticated;

do $do$
declare t text;
begin
  foreach t in array array['murid','kelas','penempatan_sesi','guru','kakitangan','tugasan_guru',
    'sesi_persekolahan','kalendar_persekolahan','tetapan_pengetua','laporan_guru_harian','laporan_berkala'] loop
    execute format('create trigger trg_audit_perubahan after insert or update or delete on public.%I
      for each row execute function public.rekod_audit_perubahan()', t);
  end loop;
end $do$;

-- 3) Tarik balik kebenaran yang tidak digunakan app. TRUNCATE memintas RLS.
revoke truncate, references, trigger, maintain on all tables in schema public from anon, authenticated;

-- 4) Jadual dan fungsi baharu tertutup secara lalai; migrasi akan datang mesti beri GRANT dengan jelas.
alter default privileges for role postgres in schema public revoke all on tables from anon, authenticated;
alter default privileges for role postgres in schema public revoke all on sequences from anon, authenticated;
alter default privileges for role postgres in schema public revoke execute on functions from anon, authenticated;
alter default privileges for role postgres revoke execute on functions from public;
