-- Doctor queue overview RPC and profile-images policy extension
-- to allow doctors to read profile images of patients assigned to them.

create or replace function public.get_doctor_queue_overview(
  p_doctor_id uuid
)
returns table(
  appointment_id uuid,
  patient_id uuid,
  patient_name text,
  patient_image_url text,
  appointment_date timestamptz,
  status text,
  notes text,
  hospital_id uuid,
  specialization_name text
)
language sql
stable
security definer
set search_path = public
as $$
  select
    a.id as appointment_id,
    a.patient_id,
    coalesce(pp.full_name, 'Patient') as patient_name,
    pt.profile_image_url as patient_image_url,
    a.appointment_date,
    a.status::text,
    a.notes,
    a.hospital_id,
    s.name as specialization_name
  from public.appointments a
  left join public.profiles pp on pp.id = a.patient_id
  left join public.patients pt on pt.id = a.patient_id
  left join public.doctors d on d.id = a.doctor_id
  left join public.specializations s on s.id = d.specialization_id
  where a.doctor_id = p_doctor_id
    and (
      auth.uid() = p_doctor_id
      or public.is_super_admin(auth.uid())
      or (
        a.hospital_id is not null
        and public.is_hospital_admin_for_hospital(auth.uid(), a.hospital_id)
      )
    )
  order by a.appointment_date asc;
$$;

grant execute on function public.get_doctor_queue_overview(uuid) to authenticated;

drop policy if exists profile_images_select on storage.objects;

create policy profile_images_select
on storage.objects
for select
to authenticated
using (
  bucket_id = 'profile-images'
  and (
    -- owner access
    name like auth.uid()::text || '/%'
    -- super admin access
    or public.is_super_admin(auth.uid())
    -- specialization shared assets
    or name like '%/specializations/%'
    -- doctor profile images (safe text match)
    or exists (
      select 1
      from public.doctors d
      where split_part(storage.objects.name, '/', 1) = d.id::text
    )
    -- patient profile images for assigned doctor
    or exists (
      select 1
      from public.appointments a
      where a.doctor_id = auth.uid()
        and split_part(storage.objects.name, '/', 1) = a.patient_id::text
    )
  )
);
