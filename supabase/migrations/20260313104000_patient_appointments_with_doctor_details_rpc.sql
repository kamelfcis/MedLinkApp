-- Return patient appointments with doctor display fields via security definer,
-- so patient UI can always show doctor name + specialization under RLS.

create or replace function public.get_patient_appointments_details(
  p_patient_id uuid
)
returns table(
  id uuid,
  doctor_id uuid,
  hospital_id uuid,
  appointment_date timestamptz,
  status text,
  notes text,
  doctor_name text,
  specialization_name text
)
language sql
stable
security definer
set search_path = public
as $$
  select
    a.id,
    a.doctor_id,
    a.hospital_id,
    a.appointment_date,
    a.status::text,
    a.notes,
    coalesce(p.full_name, 'Doctor') as doctor_name,
    s.name as specialization_name
  from public.appointments a
  left join public.profiles p on p.id = a.doctor_id
  left join public.doctors d on d.id = a.doctor_id
  left join public.specializations s on s.id = d.specialization_id
  where
    a.patient_id = p_patient_id
    and (
      auth.uid() = p_patient_id
      or public.is_super_admin(auth.uid())
    )
  order by a.appointment_date asc;
$$;

grant execute on function public.get_patient_appointments_details(uuid) to authenticated;
