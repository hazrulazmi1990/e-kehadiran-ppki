-- e-Kehadiran PPKI V2.8: Kehadiran Guru & PPM
-- Menambah 3 jadual baharu + 1 fungsi simpan. Tiada jadual sedia ada diubah atau dipadam.
-- Cara guna: Supabase > SQL Editor > New query > tampal semua > Run.

create table public.kakitangan (
  id bigint generated always as identity primary key,
  nama text not null check (char_length(btrim(nama)) between 3 and 160),
  jawatan text not null check (char_length(btrim(jawatan)) between 2 and 100),
  kategori text not null check (kategori in ('GURU','PPM')),
  guru_id bigint unique references public.guru(id),
  susunan smallint not null default 100,
  aktif boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create unique index kakitangan_nama_unik on public.kakitangan (upper(btrim(nama)));

create table public.kehadiran_kakitangan (
  id bigint generated always as identity primary key,
  kakitangan_id bigint not null references public.kakitangan(id),
  tarikh date not null,
  ujian boolean not null default false,
  status text not null check (status in ('HADIR','MC','CRK','KURSUS','CUTI','URUSAN RASMI','TIDAK HADIR')),
  catatan text check (char_length(catatan) <= 250),
  direkod_oleh uuid references auth.users(id) default auth.uid(),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (kakitangan_id, tarikh, ujian)
);
create index kehadiran_kakitangan_tarikh on public.kehadiran_kakitangan (tarikh, ujian);

create table public.audit_kehadiran_kakitangan (
  id bigint generated always as identity primary key,
  rekod_id bigint not null,
  kakitangan_id bigint not null,
  tarikh date not null,
  ujian boolean not null,
  tindakan text not null check (tindakan in ('INSERT','UPDATE','DELETE')),
  status_lama text, status_baru text,
  catatan_lama text, catatan_baru text,
  diubah_oleh uuid,
  masa_perubahan timestamptz not null default now()
);
create index audit_kk_rekod on public.audit_kehadiran_kakitangan (rekod_id);

create or replace function public.rekod_audit_kehadiran_kakitangan()
returns trigger language plpgsql security definer set search_path to '' as $$
begin
  if tg_op = 'INSERT' then
    insert into public.audit_kehadiran_kakitangan(rekod_id,kakitangan_id,tarikh,ujian,tindakan,status_baru,catatan_baru,diubah_oleh)
    values (new.id,new.kakitangan_id,new.tarikh,new.ujian,'INSERT',new.status,new.catatan,auth.uid());
    return new;
  elsif tg_op = 'UPDATE' then
    insert into public.audit_kehadiran_kakitangan(rekod_id,kakitangan_id,tarikh,ujian,tindakan,status_lama,status_baru,catatan_lama,catatan_baru,diubah_oleh)
    values (new.id,new.kakitangan_id,new.tarikh,new.ujian,'UPDATE',old.status,new.status,old.catatan,new.catatan,auth.uid());
    return new;
  else
    insert into public.audit_kehadiran_kakitangan(rekod_id,kakitangan_id,tarikh,ujian,tindakan,status_lama,catatan_lama,diubah_oleh)
    values (old.id,old.kakitangan_id,old.tarikh,old.ujian,'DELETE',old.status,old.catatan,auth.uid());
    return old;
  end if;
end $$;
create trigger trg_audit_kehadiran_kakitangan after insert or update or delete on public.kehadiran_kakitangan
  for each row execute function public.rekod_audit_kehadiran_kakitangan();

create or replace function public.sentuh_updated_at()
returns trigger language plpgsql set search_path to '' as $$
begin new.updated_at := now(); return new; end $$;
create trigger trg_kk_updated before update on public.kehadiran_kakitangan for each row execute function public.sentuh_updated_at();
create trigger trg_kakitangan_updated before update on public.kakitangan for each row execute function public.sentuh_updated_at();

-- Keselamatan: semua guru aktif boleh baca; tulis hanya melalui fungsi simpan di bawah.
alter table public.kakitangan enable row level security;
alter table public.kehadiran_kakitangan enable row level security;
alter table public.audit_kehadiran_kakitangan enable row level security;
create policy kakitangan_select on public.kakitangan for select to authenticated using ((select public.is_guru_aktif()));
create policy kakitangan_admin_all on public.kakitangan for all to authenticated using ((select public.is_admin())) with check ((select public.is_admin()));
create policy kk_select on public.kehadiran_kakitangan for select to authenticated using ((select public.is_guru_aktif()));
create policy audit_kk_admin_select on public.audit_kehadiran_kakitangan for select to authenticated using ((select public.is_admin()));
revoke insert, update, delete on public.kehadiran_kakitangan, public.audit_kehadiran_kakitangan from anon, authenticated;
revoke all on public.kakitangan, public.kehadiran_kakitangan, public.audit_kehadiran_kakitangan from anon;

-- Simpan kehadiran kakitangan bagi satu tarikh.
-- Hanya guru bertugas / guru zikir minggu itu, atau ADMIN; hanya hari sekolah; sesi UJIAN/AKTIF.
create or replace function public.simpan_kehadiran_kakitangan(p_tarikh date, p_ujian boolean, p_rekod jsonb)
returns jsonb language plpgsql security definer set search_path to '' as $$
declare
  v_tahun integer := extract(year from p_tarikh)::integer;
  r jsonb; v_id bigint; v_status text; v_catatan text; v_exp timestamptz;
  v_old public.kehadiran_kakitangan%rowtype;
  v_konflik jsonb := '[]'::jsonb; v_disimpan int := 0;
begin
  if (select auth.uid()) is null or not coalesce((select public.is_guru_aktif()), false) then
    raise exception 'Akses ditolak: akaun guru tidak aktif atau tidak disahkan.' using errcode='42501';
  end if;
  if p_tarikh is null or p_ujian is null or jsonb_typeof(p_rekod) <> 'array' then
    raise exception 'Tarikh, mod dan senarai rekod diperlukan.' using errcode='22023';
  end if;
  if not exists (select 1 from public.sesi_persekolahan s where s.tahun=v_tahun and s.status in ('UJIAN','AKTIF')) then
    raise exception 'Sesi tidak dibuka untuk merekod kehadiran.' using errcode='42501';
  end if;
  if not coalesce((select public.is_admin()), false) and not exists (
    select 1 from public.tugasan_guru t join public.guru g on g.id in (t.guru_bertugas_id, t.guru_zikir_id)
    where g.user_id=(select auth.uid()) and g.aktif and p_tarikh between t.tarikh_mula and t.tarikh_akhir) then
    raise exception 'Akses ditolak: anda bukan guru bertugas atau guru zikir bagi tarikh ini.' using errcode='42501';
  end if;
  if not exists (select 1 from public.kalendar_persekolahan k where k.sesi=v_tahun and k.tarikh=p_tarikh and k.jenis='SEKOLAH') then
    raise exception 'Tarikh ini belum disahkan sebagai hari persekolahan.' using errcode='42501';
  end if;

  for r in select * from jsonb_array_elements(p_rekod) loop
    v_id := (r->>'kakitangan_id')::bigint;
    v_status := nullif(btrim(coalesce(r->>'status','')),'');
    v_catatan := nullif(btrim(coalesce(r->>'catatan','')),'');
    v_exp := nullif(r->>'expected_updated_at','')::timestamptz;
    if v_id is null or not exists (select 1 from public.kakitangan k where k.id=v_id and k.aktif) then
      raise exception 'Kakitangan tidak sah atau tidak aktif.' using errcode='22023';
    end if;
    if v_status is not null and v_status not in ('HADIR','MC','CRK','KURSUS','CUTI','URUSAN RASMI','TIDAK HADIR') then
      raise exception 'Status kehadiran kakitangan tidak sah.' using errcode='22023';
    end if;
    if char_length(coalesce(v_catatan,'')) > 250 then
      raise exception 'Catatan terlalu panjang.' using errcode='22023';
    end if;

    select * into v_old from public.kehadiran_kakitangan
      where kakitangan_id=v_id and tarikh=p_tarikh and ujian=p_ujian for update;

    if coalesce((r->>'expect_existing')::boolean,false) <> (v_old.id is not null)
       or (v_old.id is not null and v_old.updated_at is distinct from v_exp) then
      v_konflik := v_konflik || jsonb_build_object('kakitangan_id', v_id);
      continue;
    end if;

    if v_status is null then
      if v_old.id is not null then
        if not coalesce((select public.is_admin()), false) then
          raise exception 'Hanya ADMIN boleh mengosongkan kehadiran.' using errcode='42501';
        end if;
        delete from public.kehadiran_kakitangan where id=v_old.id;
        v_disimpan := v_disimpan + 1;
      end if;
    elsif v_old.id is not null then
      if v_old.status is distinct from v_status or v_old.catatan is distinct from (case when v_status='HADIR' then null else v_catatan end) then
        update public.kehadiran_kakitangan set status=v_status,
          catatan=case when v_status='HADIR' then null else v_catatan end,
          direkod_oleh=(select auth.uid()) where id=v_old.id;
        v_disimpan := v_disimpan + 1;
      end if;
    else
      insert into public.kehadiran_kakitangan(kakitangan_id,tarikh,ujian,status,catatan,direkod_oleh)
      values (v_id,p_tarikh,p_ujian,v_status,case when v_status='HADIR' then null else v_catatan end,(select auth.uid()));
      v_disimpan := v_disimpan + 1;
    end if;
  end loop;

  return jsonb_build_object('ok', jsonb_array_length(v_konflik)=0, 'disimpan', v_disimpan, 'konflik', v_konflik);
end $$;
revoke all on function public.simpan_kehadiran_kakitangan(date,boolean,jsonb) from public, anon;
grant execute on function public.simpan_kehadiran_kakitangan(date,boolean,jsonb) to authenticated;
revoke all on function public.rekod_audit_kehadiran_kakitangan() from public, anon, authenticated;

-- Senarai kakitangan dimasukkan terus ke Supabase oleh ADMIN (05/12/2026).
-- Nama kakitangan TIDAK disimpan dalam repositori GitHub.
