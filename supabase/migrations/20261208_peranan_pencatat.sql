-- V2.8: Peranan PENCATAT (PPM sandaran) — boleh rekod kehadiran murid setiap hari sekolah.
-- Tidak boleh isi laporan bertugas, kehadiran Guru & PPM, atau tetapan ADMIN.
-- Akaun sebenar ditambah oleh ADMIN (bukan dalam fail awam ini).

ALTER TABLE public.guru DROP CONSTRAINT IF EXISTS guru_peranan_check;
ALTER TABLE public.guru ADD CONSTRAINT guru_peranan_check
  CHECK (peranan = ANY (ARRAY['ADMIN'::text, 'GURU'::text, 'PENCATAT'::text]));

-- Pencatat tidak boleh dijadualkan sebagai guru bertugas / zikir
CREATE OR REPLACE FUNCTION public.semak_tugasan_bukan_pencatat()
RETURNS trigger LANGUAGE plpgsql SET search_path TO '' AS $$
BEGIN
  IF EXISTS (SELECT 1 FROM public.guru g
             WHERE g.peranan = 'PENCATAT'
               AND g.id IN (NEW.guru_bertugas_id, NEW.guru_zikir_id)) THEN
    RAISE EXCEPTION 'Pencatat kehadiran tidak boleh dijadualkan sebagai guru bertugas atau zikir.'
      USING ERRCODE = '42501';
  END IF;
  RETURN NEW;
END $$;

DROP TRIGGER IF EXISTS tugasan_bukan_pencatat ON public.tugasan_guru;
CREATE TRIGGER tugasan_bukan_pencatat
  BEFORE INSERT OR UPDATE ON public.tugasan_guru
  FOR EACH ROW EXECUTE FUNCTION public.semak_tugasan_bukan_pencatat();

-- simpan_kehadiran_v272: langkah 4 kini juga benarkan PENCATAT aktif
CREATE OR REPLACE FUNCTION public.simpan_kehadiran_v272(p_murid_id text, p_kelas_id text, p_tarikh date, p_status text, p_sebab text, p_expected_updated_at timestamp with time zone, p_expect_existing boolean)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
  v_murid_id public.murid.id%TYPE;
  v_kelas_id public.kelas.id%TYPE;
  v_old public.kehadiran%ROWTYPE;
  v_tahun integer;
BEGIN
  -- 1. Pastikan pengguna ialah guru aktif
  IF (SELECT auth.uid()) IS NULL
     OR NOT COALESCE((SELECT public.is_guru_aktif()), FALSE) THEN
    RAISE EXCEPTION 'Akses ditolak: akaun guru tidak aktif atau tidak disahkan.' USING ERRCODE = '42501';
  END IF;

  -- 2. Semak parameter
  IF p_tarikh IS NULL
     OR NULLIF(TRIM(COALESCE(p_murid_id, '')), '') IS NULL
     OR NULLIF(TRIM(COALESCE(p_kelas_id, '')), '') IS NULL THEN
    RAISE EXCEPTION 'ID murid, ID kelas dan tarikh diperlukan.' USING ERRCODE = '22023';
  END IF;
  IF p_status IS NOT NULL AND p_status NOT IN ('HADIR', 'TIDAK HADIR') THEN
    RAISE EXCEPTION 'Status kehadiran tidak sah.' USING ERRCODE = '22023';
  END IF;
  IF p_status IS NOT NULL AND LENGTH(COALESCE(p_sebab, '')) > 250 THEN
    RAISE EXCEPTION 'Sebab tidak hadir terlalu panjang.' USING ERRCODE = '22023';
  END IF;

  v_tahun := EXTRACT(YEAR FROM p_tarikh)::integer;

  -- 3. Sesi mesti UJIAN atau AKTIF
  IF NOT EXISTS (SELECT 1 FROM public.sesi_persekolahan s
                 WHERE s.tahun = v_tahun AND s.status IN ('UJIAN', 'AKTIF')) THEN
    RAISE EXCEPTION 'Sesi tidak dibuka untuk merekod kehadiran.' USING ERRCODE = '42501';
  END IF;

  -- 4. ADMIN, PENCATAT aktif, atau guru bertugas / zikir bagi tarikh ini
  IF NOT COALESCE((SELECT public.is_admin()), FALSE)
     AND NOT EXISTS (SELECT 1 FROM public.guru g
                     WHERE g.user_id = (SELECT auth.uid())
                       AND g.aktif = TRUE AND g.peranan = 'PENCATAT')
     AND NOT EXISTS (
       SELECT 1 FROM public.tugasan_guru t
       JOIN public.guru g ON (g.id = t.guru_bertugas_id OR g.id = t.guru_zikir_id)
       WHERE g.user_id = (SELECT auth.uid()) AND g.aktif = TRUE
         AND p_tarikh BETWEEN t.tarikh_mula AND t.tarikh_akhir) THEN
    RAISE EXCEPTION 'Akses ditolak: anda bukan guru bertugas, guru zikir atau pencatat kehadiran bagi tarikh ini.' USING ERRCODE = '42501';
  END IF;

  -- 5. Rekod hanya pada hari sekolah
  IF p_status IS NOT NULL AND NOT EXISTS (
    SELECT 1 FROM public.kalendar_persekolahan k
    WHERE k.sesi = v_tahun AND k.tarikh = p_tarikh AND k.jenis = 'SEKOLAH') THEN
    RAISE EXCEPTION 'Tarikh ini belum disahkan sebagai hari persekolahan.' USING ERRCODE = '42501';
  END IF;

  -- 6. Sahkan penempatan murid
  SELECT id INTO v_murid_id FROM public.murid WHERE id::text = p_murid_id;
  SELECT id INTO v_kelas_id FROM public.kelas WHERE id::text = p_kelas_id;
  IF v_murid_id IS NULL OR v_kelas_id IS NULL OR NOT EXISTS (
       SELECT 1 FROM public.penempatan_sesi p
       WHERE p.murid_id = v_murid_id AND p.kelas_id = v_kelas_id
         AND p.sesi = v_tahun AND p.aktif = TRUE) THEN
    RAISE EXCEPTION 'Murid bukan ahli aktif kelas tersebut dalam sesi dipilih.' USING ERRCODE = '42501';
  END IF;

  -- 7. Perlindungan konflik
  SELECT * INTO v_old FROM public.kehadiran
  WHERE murid_id = v_murid_id AND tarikh = p_tarikh FOR UPDATE;
  IF COALESCE(p_expect_existing, FALSE) <> (v_old.id IS NOT NULL) THEN
    RETURN jsonb_build_object('ok', FALSE, 'conflict', TRUE,
      'reason', 'Rekod telah ditambah atau dipadam pada peranti lain.');
  END IF;
  IF v_old.id IS NOT NULL AND (p_expected_updated_at IS NULL
       OR v_old.updated_at IS DISTINCT FROM p_expected_updated_at) THEN
    RETURN jsonb_build_object('ok', FALSE, 'conflict', TRUE,
      'reason', 'Rekod berubah selepas paparan terakhir.');
  END IF;

  -- 8. Simpan atau kosongkan rekod
  IF p_status IS NULL THEN
    IF NOT COALESCE((SELECT public.is_admin()), FALSE) THEN
      RAISE EXCEPTION 'Hanya ADMIN boleh mengosongkan kehadiran.' USING ERRCODE = '42501';
    END IF;
    DELETE FROM public.kehadiran WHERE id = v_old.id;
  ELSIF v_old.id IS NOT NULL THEN
    UPDATE public.kehadiran
    SET status = p_status,
        sebab = CASE WHEN p_status = 'HADIR' THEN NULL ELSE NULLIF(TRIM(COALESCE(p_sebab, '')), '') END
    WHERE id = v_old.id;
  ELSE
    BEGIN
      INSERT INTO public.kehadiran(murid_id, kelas_id, tarikh, status, sebab)
      VALUES (v_murid_id, v_kelas_id, p_tarikh, p_status,
        CASE WHEN p_status = 'HADIR' THEN NULL ELSE NULLIF(TRIM(COALESCE(p_sebab, '')), '') END);
    EXCEPTION WHEN unique_violation THEN
      RETURN jsonb_build_object('ok', FALSE, 'conflict', TRUE,
        'reason', 'Rekod ditambah serentak pada peranti lain.');
    END;
  END IF;

  RETURN jsonb_build_object('ok', TRUE, 'conflict', FALSE);
END;
$function$;

REVOKE ALL ON FUNCTION public.simpan_kehadiran_v272(text,text,date,text,text,timestamptz,boolean) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.simpan_kehadiran_v272(text,text,date,text,text,timestamptz,boolean) TO authenticated;
REVOKE ALL ON FUNCTION public.semak_tugasan_bukan_pencatat() FROM PUBLIC, anon, authenticated;
