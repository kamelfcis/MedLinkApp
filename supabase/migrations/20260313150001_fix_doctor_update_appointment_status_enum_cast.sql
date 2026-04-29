-- Fix enum cast for doctor appointment status updates.
-- appointments.status is public.appointment_status, so cast incoming text safely.

create or replace function public.doctor_update_appointment_status(
  p_appointment_id uuid,
  p_status text
)
returns boolean
language plpgsql
security definer
set search_path = public
as $$
declare
  v_status public.appointment_status;
begin
  v_status := lower(trim(coalesce(p_status, '')))::public.appointment_status;

  update public.appointments a
  set status = v_status
  where a.id = p_appointment_id
    and (
      a.doctor_id = auth.uid()
      or public.is_super_admin(auth.uid())
      or (
        a.hospital_id is not null
        and public.is_hospital_admin_for_hospital(auth.uid(), a.hospital_id)
      )
    );

  return found;
exception
  when invalid_text_representation then
    raise exception 'Invalid appointment status';
end;
$$;

grant execute on function public.doctor_update_appointment_status(uuid, text) to authenticated;
