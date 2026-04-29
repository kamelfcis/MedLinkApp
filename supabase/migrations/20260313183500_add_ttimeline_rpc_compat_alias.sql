-- Backward-compatibility alias for typo'd RPC name used by older app builds.
-- Keeps existing behavior by delegating to the correctly named function.

create or replace function public.get_patient_ttimeline_doctors(
  p_patient_id uuid
)
returns table(
  doctor_id uuid,
  doctor_name text,
  specialization_name text,
  medical_records_count integer,
  prescriptions_count integer,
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

grant execute on function public.get_patient_ttimeline_doctors(uuid) to authenticated;
