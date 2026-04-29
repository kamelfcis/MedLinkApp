-- Public patient profile page (plain patient ID URL).
-- Exposes read-only RPCs for anon/authenticated role.

create or replace function public.public_get_patient_profile_overview(
  p_patient_id uuid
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
  select
    p.id as patient_id,
    coalesce(pr.full_name, 'Patient') as full_name,
    pr.phone_number,
    p.profile_image_url,
    p.insurance_provider,
    p.national_id,
    p.created_at
  from public.patients p
  left join public.profiles pr on pr.id = p.id
  where p.id = p_patient_id
  limit 1;
$$;

create or replace function public.public_get_patient_timeline_overview(
  p_patient_id uuid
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
  with timeline as (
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
    from public.medical_records mr
    left join public.profiles dp on dp.id = mr.doctor_id
    left join public.doctors d on d.id = mr.doctor_id
    left join public.specializations s on s.id = d.specialization_id
    where mr.patient_id = p_patient_id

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
    from public.prescriptions prc
    left join public.profiles dp on dp.id = prc.doctor_id
    left join public.doctors d on d.id = prc.doctor_id
    left join public.specializations s on s.id = d.specialization_id
    where prc.patient_id = p_patient_id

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
    from public.lab_tests lt
    left join public.profiles dp on dp.id = lt.doctor_id
    left join public.doctors d on d.id = lt.doctor_id
    left join public.specializations s on s.id = d.specialization_id
    where lt.patient_id = p_patient_id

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
    from public.scans sc
    left join public.profiles dp on dp.id = sc.doctor_id
    left join public.doctors d on d.id = sc.doctor_id
    left join public.specializations s on s.id = d.specialization_id
    where sc.patient_id = p_patient_id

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
    from public.allergies a
    where a.patient_id = p_patient_id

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
    from public.chronic_conditions cc
    where cc.patient_id = p_patient_id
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

grant execute on function public.public_get_patient_profile_overview(uuid) to anon, authenticated;
grant execute on function public.public_get_patient_timeline_overview(uuid) to anon, authenticated;

drop policy if exists public_patient_media_anon_select on storage.objects;
create policy public_patient_media_anon_select
on storage.objects
for select
to anon
using (
  bucket_id in ('profile-images', 'scan-attachments', 'lab-tests-attachments')
);
