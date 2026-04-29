-- Add lab tests to patient timeline doctor cards and doctor-specific details.

drop function if exists public.get_patient_ttimeline_doctors(uuid);
drop function if exists public.get_patient_timeline_doctors(uuid);

create or replace function public.get_patient_timeline_doctors(
  p_patient_id uuid
)
returns table(
  doctor_id uuid,
  doctor_name text,
  specialization_name text,
  medical_records_count integer,
  prescriptions_count integer,
  lab_tests_count integer,
  scans_count integer,
  latest_entry_at timestamptz
)
language sql
stable
security definer
set search_path = public
as $$
  with relevant_doctors as (
    select mr.doctor_id
    from public.medical_records mr
    where mr.patient_id = p_patient_id
      and mr.doctor_id is not null
    union
    select pr.doctor_id
    from public.prescriptions pr
    where pr.patient_id = p_patient_id
      and pr.doctor_id is not null
    union
    select lt.doctor_id
    from public.lab_tests lt
    where lt.patient_id = p_patient_id
      and lt.doctor_id is not null
    union
    select sc.doctor_id
    from public.scans sc
    where sc.patient_id = p_patient_id
      and sc.doctor_id is not null
  )
  select
    d.id as doctor_id,
    coalesce(pp.full_name, 'Doctor') as doctor_name,
    coalesce(s.name, 'General') as specialization_name,
    (
      select count(*)::int
      from public.medical_records mr
      where mr.patient_id = p_patient_id
        and mr.doctor_id = d.id
    ) as medical_records_count,
    (
      select count(*)::int
      from public.prescriptions pr
      where pr.patient_id = p_patient_id
        and pr.doctor_id = d.id
    ) as prescriptions_count,
    (
      select count(*)::int
      from public.lab_tests lt
      where lt.patient_id = p_patient_id
        and lt.doctor_id = d.id
    ) as lab_tests_count,
    (
      select count(*)::int
      from public.scans sc
      where sc.patient_id = p_patient_id
        and sc.doctor_id = d.id
    ) as scans_count,
    (
      select max(t.ts)
      from (
        select mr.created_at as ts
        from public.medical_records mr
        where mr.patient_id = p_patient_id
          and mr.doctor_id = d.id
        union all
        select pr.created_at as ts
        from public.prescriptions pr
        where pr.patient_id = p_patient_id
          and pr.doctor_id = d.id
        union all
        select lt.created_at as ts
        from public.lab_tests lt
        where lt.patient_id = p_patient_id
          and lt.doctor_id = d.id
        union all
        select sc.created_at as ts
        from public.scans sc
        where sc.patient_id = p_patient_id
          and sc.doctor_id = d.id
      ) t
    ) as latest_entry_at
  from relevant_doctors rd
  join public.doctors d on d.id = rd.doctor_id
  left join public.profiles pp on pp.id = d.id
  left join public.specializations s on s.id = d.specialization_id
  where auth.uid() = p_patient_id or public.is_super_admin(auth.uid())
  order by latest_entry_at desc nulls last;
$$;

create or replace function public.get_patient_ttimeline_doctors(
  p_patient_id uuid
)
returns table(
  doctor_id uuid,
  doctor_name text,
  specialization_name text,
  medical_records_count integer,
  prescriptions_count integer,
  lab_tests_count integer,
  scans_count integer,
  latest_entry_at timestamptz
)
language sql
stable
security definer
set search_path = public
as $$
  select *
  from public.get_patient_timeline_doctors(p_patient_id);
$$;

drop function if exists public.get_patient_timeline_entries_by_doctor(uuid, uuid);

create or replace function public.get_patient_timeline_entries_by_doctor(
  p_patient_id uuid,
  p_doctor_id uuid
)
returns table(
  entry_type text,
  title text,
  subtitle text,
  created_at timestamptz,
  attachment_url text
)
language sql
stable
security definer
set search_path = public
as $$
  with timeline_entries as (
    select
      'medical_record'::text as entry_type,
      coalesce(mr.diagnosis, 'Diagnosis update') as title,
      coalesce(mr.notes, 'Medical note recorded') as subtitle,
      mr.created_at,
      null::text as attachment_url
    from public.medical_records mr
    where mr.patient_id = p_patient_id
      and mr.doctor_id = p_doctor_id

    union all

    select
      'prescription'::text as entry_type,
      coalesce(pr.medication_name, 'Prescription') as title,
      coalesce(
        trim(
          both ' '
          from concat(
            'Dosage: ',
            coalesce(pr.dosage, '-'),
            ' | Duration: ',
            coalesce(pr.duration, '-'),
            case
              when coalesce(pr.instructions, '') = '' then ''
              else ' | ' || pr.instructions
            end
          )
        ),
        'Prescription details'
      ) as subtitle,
      pr.created_at,
      null::text as attachment_url
    from public.prescriptions pr
    where pr.patient_id = p_patient_id
      and pr.doctor_id = p_doctor_id

    union all

    select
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
      coalesce(lt.storage_path, lt.file_url) as attachment_url
    from public.lab_tests lt
    where lt.patient_id = p_patient_id
      and lt.doctor_id = p_doctor_id

    union all

    select
      'scan'::text as entry_type,
      coalesce(sc.scan_type, 'Scan') as title,
      coalesce(sc.notes, 'No notes') as subtitle,
      sc.created_at,
      coalesce(sc.storage_path, sc.file_url) as attachment_url
    from public.scans sc
    where sc.patient_id = p_patient_id
      and sc.doctor_id = p_doctor_id
  )
  select
    te.entry_type,
    te.title,
    te.subtitle,
    te.created_at,
    te.attachment_url
  from timeline_entries te
  where auth.uid() = p_patient_id or public.is_super_admin(auth.uid())
  order by te.created_at desc;
$$;

grant execute on function public.get_patient_timeline_doctors(uuid) to authenticated;
grant execute on function public.get_patient_ttimeline_doctors(uuid) to authenticated;
grant execute on function public.get_patient_timeline_entries_by_doctor(uuid, uuid) to authenticated;
