-- Secure tokenized public patient share links with section gating + expiry.

create table if not exists public.patient_public_share_links (
  id uuid primary key default gen_random_uuid(),
  patient_id uuid not null references public.patients(id) on delete cascade,
  token text not null unique,
  expires_at timestamptz not null,
  show_profile_basic boolean not null default true,
  show_medical_records boolean not null default true,
  show_prescriptions boolean not null default true,
  show_lab_tests boolean not null default true,
  show_scans boolean not null default true,
  show_allergies boolean not null default true,
  show_chronic_conditions boolean not null default true,
  revoked_at timestamptz,
  created_at timestamptz not null default timezone('utc', now())
);

create index if not exists idx_patient_public_share_links_patient_id
  on public.patient_public_share_links(patient_id);
create index if not exists idx_patient_public_share_links_expires_at
  on public.patient_public_share_links(expires_at desc);
create index if not exists idx_patient_public_share_links_token
  on public.patient_public_share_links(token);

alter table public.patient_public_share_links enable row level security;

drop policy if exists patient_public_share_links_select_owner on public.patient_public_share_links;
create policy patient_public_share_links_select_owner
on public.patient_public_share_links
for select
to authenticated
using (auth.uid() = patient_id or public.is_super_admin(auth.uid()));

drop policy if exists patient_public_share_links_insert_owner on public.patient_public_share_links;
create policy patient_public_share_links_insert_owner
on public.patient_public_share_links
for insert
to authenticated
with check (auth.uid() = patient_id or public.is_super_admin(auth.uid()));

drop policy if exists patient_public_share_links_update_owner on public.patient_public_share_links;
create policy patient_public_share_links_update_owner
on public.patient_public_share_links
for update
to authenticated
using (auth.uid() = patient_id or public.is_super_admin(auth.uid()))
with check (auth.uid() = patient_id or public.is_super_admin(auth.uid()));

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
    v_token := lower(encode(gen_random_bytes(24), 'hex'));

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

create or replace function public.get_public_share_link_meta(
  p_token text
)
returns table(
  valid boolean,
  is_expired boolean,
  patient_id uuid,
  expires_at timestamptz,
  show_profile_basic boolean,
  show_medical_records boolean,
  show_prescriptions boolean,
  show_lab_tests boolean,
  show_scans boolean,
  show_allergies boolean,
  show_chronic_conditions boolean
)
language sql
stable
security definer
set search_path = public
as $$
  with link as (
    select
      l.patient_id,
      l.expires_at,
      l.show_profile_basic,
      l.show_medical_records,
      l.show_prescriptions,
      l.show_lab_tests,
      l.show_scans,
      l.show_allergies,
      l.show_chronic_conditions,
      (l.revoked_at is null and l.expires_at > timezone('utc', now())) as is_valid
    from public.patient_public_share_links l
    where l.token = p_token
    order by l.created_at desc
    limit 1
  )
  select
    coalesce(link.is_valid, false) as valid,
    case
      when link.patient_id is null then false
      else link.expires_at <= timezone('utc', now())
    end as is_expired,
    link.patient_id,
    link.expires_at,
    coalesce(link.show_profile_basic, false),
    coalesce(link.show_medical_records, false),
    coalesce(link.show_prescriptions, false),
    coalesce(link.show_lab_tests, false),
    coalesce(link.show_scans, false),
    coalesce(link.show_allergies, false),
    coalesce(link.show_chronic_conditions, false)
  from link
  union all
  select
    false, false, null::uuid, null::timestamptz,
    false, false, false, false, false, false, false
  where not exists (select 1 from link);
$$;

drop function if exists public.public_get_patient_profile_overview(uuid);
create or replace function public.public_get_patient_profile_overview(
  p_token text
)
returns table(
  patient_id uuid,
  full_name text,
  phone_number text,
  profile_image_url text,
  insurance_provider text,
  national_id text,
  created_at timestamptz
)
language sql
stable
security definer
set search_path = public
as $$
  with meta as (
    select *
    from public.get_public_share_link_meta(p_token)
    limit 1
  )
  select
    p.id as patient_id,
    coalesce(pr.full_name, 'Patient') as full_name,
    pr.phone_number,
    p.profile_image_url,
    p.insurance_provider,
    p.national_id,
    p.created_at
  from meta
  join public.patients p on p.id = meta.patient_id
  left join public.profiles pr on pr.id = p.id
  where meta.valid = true
    and meta.show_profile_basic = true
  limit 1;
$$;

drop function if exists public.public_get_patient_timeline_overview(uuid);
create or replace function public.public_get_patient_timeline_overview(
  p_token text
)
returns table(
  entry_id uuid,
  entry_type text,
  title text,
  subtitle text,
  created_at timestamptz,
  doctor_name text,
  specialization_name text,
  attachment_bucket text,
  attachment_url text
)
language sql
stable
security definer
set search_path = public
as $$
  with meta as (
    select *
    from public.get_public_share_link_meta(p_token)
    limit 1
  ),
  timeline as (
    select
      mr.id as entry_id,
      'medical_record'::text as entry_type,
      coalesce(mr.diagnosis, 'Diagnosis update') as title,
      coalesce(mr.notes, 'Medical note recorded') as subtitle,
      mr.created_at,
      coalesce(dp.full_name, 'Doctor') as doctor_name,
      coalesce(s.name, 'General') as specialization_name,
      null::text as attachment_bucket,
      null::text as attachment_url
    from meta
    join public.medical_records mr on mr.patient_id = meta.patient_id
    left join public.profiles dp on dp.id = mr.doctor_id
    left join public.doctors d on d.id = mr.doctor_id
    left join public.specializations s on s.id = d.specialization_id
    where meta.valid = true and meta.show_medical_records = true

    union all

    select
      prc.id as entry_id,
      'prescription'::text as entry_type,
      coalesce(prc.medication_name, 'Prescription') as title,
      coalesce(
        trim(
          both ' '
          from concat(
            'Dosage: ',
            coalesce(prc.dosage, '-'),
            ' | Duration: ',
            coalesce(prc.duration, '-'),
            case
              when coalesce(prc.instructions, '') = '' then ''
              else ' | ' || prc.instructions
            end
          )
        ),
        'Prescription details'
      ) as subtitle,
      prc.created_at,
      coalesce(dp.full_name, 'Doctor') as doctor_name,
      coalesce(s.name, 'General') as specialization_name,
      null::text as attachment_bucket,
      null::text as attachment_url
    from meta
    join public.prescriptions prc on prc.patient_id = meta.patient_id
    left join public.profiles dp on dp.id = prc.doctor_id
    left join public.doctors d on d.id = prc.doctor_id
    left join public.specializations s on s.id = d.specialization_id
    where meta.valid = true and meta.show_prescriptions = true

    union all

    select
      lt.id as entry_id,
      'lab_test'::text as entry_type,
      coalesce(lt.test_name, 'Lab Test') as title,
      coalesce(
        trim(
          both ' '
          from concat(
            'Result: ',
            coalesce(lt.result_value, '-'),
            ' | Range: ',
            coalesce(lt.normal_range, '-'),
            ' | Unit: ',
            coalesce(lt.unit, '-')
          )
        ),
        'Lab test details'
      ) as subtitle,
      lt.created_at,
      coalesce(dp.full_name, 'Doctor') as doctor_name,
      coalesce(s.name, 'General') as specialization_name,
      coalesce(lt.storage_bucket, 'lab-tests-attachments') as attachment_bucket,
      coalesce(lt.storage_path, lt.file_url) as attachment_url
    from meta
    join public.lab_tests lt on lt.patient_id = meta.patient_id
    left join public.profiles dp on dp.id = lt.doctor_id
    left join public.doctors d on d.id = lt.doctor_id
    left join public.specializations s on s.id = d.specialization_id
    where meta.valid = true and meta.show_lab_tests = true

    union all

    select
      sc.id as entry_id,
      'scan'::text as entry_type,
      coalesce(sc.scan_type, 'Scan') as title,
      coalesce(sc.notes, 'No notes') as subtitle,
      sc.created_at,
      coalesce(dp.full_name, 'Doctor') as doctor_name,
      coalesce(s.name, 'General') as specialization_name,
      coalesce(sc.storage_bucket, 'scan-attachments') as attachment_bucket,
      coalesce(sc.storage_path, sc.file_url) as attachment_url
    from meta
    join public.scans sc on sc.patient_id = meta.patient_id
    left join public.profiles dp on dp.id = sc.doctor_id
    left join public.doctors d on d.id = sc.doctor_id
    left join public.specializations s on s.id = d.specialization_id
    where meta.valid = true and meta.show_scans = true

    union all

    select
      a.id as entry_id,
      'allergy'::text as entry_type,
      coalesce(a.allergen_name, 'Allergy') as title,
      coalesce(
        trim(
          both ' '
          from concat(
            'Severity: ',
            coalesce(a.severity, '-'),
            case
              when coalesce(a.reaction, '') = '' then ''
              else ' | Reaction: ' || a.reaction
            end
          )
        ),
        'Allergy details'
      ) as subtitle,
      a.created_at,
      null::text as doctor_name,
      null::text as specialization_name,
      null::text as attachment_bucket,
      null::text as attachment_url
    from meta
    join public.allergies a on a.patient_id = meta.patient_id
    where meta.valid = true and meta.show_allergies = true

    union all

    select
      cc.id as entry_id,
      'chronic_condition'::text as entry_type,
      coalesce(cc.condition_name, 'Chronic condition') as title,
      coalesce(cc.notes, 'Condition note recorded') as subtitle,
      cc.created_at,
      null::text as doctor_name,
      null::text as specialization_name,
      null::text as attachment_bucket,
      null::text as attachment_url
    from meta
    join public.chronic_conditions cc on cc.patient_id = meta.patient_id
    where meta.valid = true and meta.show_chronic_conditions = true
  )
  select
    t.entry_id,
    t.entry_type,
    t.title,
    t.subtitle,
    t.created_at,
    t.doctor_name,
    t.specialization_name,
    t.attachment_bucket,
    t.attachment_url
  from timeline t
  order by t.created_at desc;
$$;

grant execute on function public.create_patient_public_share_link(uuid, boolean, boolean, boolean, boolean, boolean, boolean, boolean, integer) to authenticated;
grant execute on function public.get_public_share_link_meta(text) to anon, authenticated;
grant execute on function public.public_get_patient_profile_overview(text) to anon, authenticated;
grant execute on function public.public_get_patient_timeline_overview(text) to anon, authenticated;
