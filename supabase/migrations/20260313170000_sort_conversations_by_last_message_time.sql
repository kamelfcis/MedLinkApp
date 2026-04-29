-- Sort patient/doctor conversations by latest message timestamp.
-- Also expose last_message_at to clients.

drop function if exists public.get_patient_conversations_overview(uuid);
create or replace function public.get_patient_conversations_overview(
  p_patient_id uuid
)
returns table(
  id uuid,
  appointment_id uuid,
  appointment_date timestamptz,
  appointment_status text,
  doctor_id uuid,
  doctor_name text,
  last_message text,
  last_message_at timestamptz,
  unread_count bigint
)
language sql
stable
security definer
set search_path = public
as $$
  select
    c.id,
    c.appointment_id,
    a.appointment_date,
    a.status::text as appointment_status,
    c.doctor_id,
    coalesce(dp.full_name, 'Doctor') as doctor_name,
    lm.message_text as last_message,
    lm.created_at as last_message_at,
    (
      select count(*)
      from public.messages um
      where um.conversation_id = c.id
        and um.sender_id <> p_patient_id
        and coalesce(um.is_read, false) = false
    ) as unread_count
  from public.conversations c
  join public.appointments a on a.id = c.appointment_id
  left join public.profiles dp on dp.id = c.doctor_id
  left join lateral (
    select m.message_text, m.created_at
    from public.messages m
    where m.conversation_id = c.id
    order by m.created_at desc
    limit 1
  ) lm on true
  where c.patient_id = p_patient_id
    and c.appointment_id is not null
    and (auth.uid() = p_patient_id or public.is_super_admin(auth.uid()))
  order by coalesce(lm.created_at, a.appointment_date, c.created_at) desc;
$$;

drop function if exists public.get_doctor_conversations_overview(uuid);
create or replace function public.get_doctor_conversations_overview(
  p_doctor_id uuid
)
returns table(
  id uuid,
  appointment_id uuid,
  appointment_date timestamptz,
  appointment_status text,
  patient_id uuid,
  patient_name text,
  last_message text,
  last_message_at timestamptz,
  unread_count bigint
)
language sql
stable
security definer
set search_path = public
as $$
  select
    c.id,
    c.appointment_id,
    a.appointment_date,
    a.status::text as appointment_status,
    c.patient_id,
    coalesce(pp.full_name, 'Patient') as patient_name,
    lm.message_text as last_message,
    lm.created_at as last_message_at,
    (
      select count(*)
      from public.messages um
      where um.conversation_id = c.id
        and um.sender_id <> p_doctor_id
        and coalesce(um.is_read, false) = false
    ) as unread_count
  from public.conversations c
  join public.appointments a on a.id = c.appointment_id
  left join public.profiles pp on pp.id = c.patient_id
  left join lateral (
    select m.message_text, m.created_at
    from public.messages m
    where m.conversation_id = c.id
    order by m.created_at desc
    limit 1
  ) lm on true
  where c.doctor_id = p_doctor_id
    and c.appointment_id is not null
    and (auth.uid() = p_doctor_id or public.is_super_admin(auth.uid()))
  order by coalesce(lm.created_at, a.appointment_date, c.created_at) desc;
$$;

grant execute on function public.get_patient_conversations_overview(uuid) to authenticated;
grant execute on function public.get_doctor_conversations_overview(uuid) to authenticated;
