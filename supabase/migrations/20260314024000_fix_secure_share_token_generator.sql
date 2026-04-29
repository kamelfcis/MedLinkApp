-- Fix token generation in secure QR share RPC.
-- Some Supabase environments do not expose gen_random_bytes() on this search_path.

create or replace function public.create_patient_public_share_link(
  p_patient_id uuid,
  p_show_profile_basic boolean default true,
  p_show_medical_records boolean default true,
  p_show_prescriptions boolean default true,
  p_show_lab_tests boolean default true,
  p_show_scans boolean default true,
  p_show_allergies boolean default true,
  p_show_chronic_conditions boolean default true,
  p_lifetime_minutes integer default 15
)
returns table(
  token text,
  expires_at timestamptz,
  patient_id uuid
)
language plpgsql
security definer
set search_path = public
as $$
declare
  v_token text;
  v_expires_at timestamptz;
  v_attempts int := 0;
  v_minutes int := greatest(1, least(coalesce(p_lifetime_minutes, 15), 60 * 24 * 7));
begin
  if auth.uid() is null then
    raise exception 'Authentication required';
  end if;
  if auth.uid() <> p_patient_id and not public.is_super_admin(auth.uid()) then
    raise exception 'Not allowed';
  end if;
  if not exists (select 1 from public.patients p where p.id = p_patient_id) then
    raise exception 'Patient not found';
  end if;

  v_expires_at := timezone('utc', now()) + make_interval(mins => v_minutes);

  loop
    v_attempts := v_attempts + 1;
    if v_attempts > 10 then
      raise exception 'Could not generate secure token';
    end if;

    -- Extension-agnostic token generation (no gen_random_bytes dependency).
    v_token :=
      md5(random()::text || clock_timestamp()::text || p_patient_id::text || v_attempts::text) ||
      md5(random()::text || clock_timestamp()::text || p_patient_id::text || (v_attempts + 1000)::text);

    begin
      insert into public.patient_public_share_links (
        patient_id,
        token,
        expires_at,
        show_profile_basic,
        show_medical_records,
        show_prescriptions,
        show_lab_tests,
        show_scans,
        show_allergies,
        show_chronic_conditions
      ) values (
        p_patient_id,
        v_token,
        v_expires_at,
        coalesce(p_show_profile_basic, false),
        coalesce(p_show_medical_records, false),
        coalesce(p_show_prescriptions, false),
        coalesce(p_show_lab_tests, false),
        coalesce(p_show_scans, false),
        coalesce(p_show_allergies, false),
        coalesce(p_show_chronic_conditions, false)
      );
      exit;
    exception
      when unique_violation then
        null;
    end;
  end loop;

  return query
  select v_token, v_expires_at, p_patient_id;
end;
$$;
