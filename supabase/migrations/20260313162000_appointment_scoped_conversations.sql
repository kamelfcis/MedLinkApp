-- Make chat conversations appointment-scoped (one conversation per appointment).
-- Adds safe RPC to get/create conversation for a specific appointment.

alter table public.conversations
  add column if not exists appointment_id uuid references public.appointments(id) on delete cascade;

drop index if exists idx_conversations_appointment_id;
create index idx_conversations_appointment_id
  on public.conversations(appointment_id);

do $$
begin
  if exists (
    select 1
    from pg_constraint
    where conname = 'conversations_patient_id_doctor_id_key'
      and conrelid = 'public.conversations'::regclass
  ) then
    alter table public.conversations
      drop constraint conversations_patient_id_doctor_id_key;
  end if;
end
$$;

drop index if exists conversations_appointment_id_key;
create unique index conversations_appointment_id_key
  on public.conversations(appointment_id)
  where appointment_id is not null;

-- Backfill old conversations to latest matching appointment for same pair.
with latest_pair_appointments as (
  select
    a.patient_id,
    a.doctor_id,
    max(a.appointment_date) as latest_date
  from public.appointments a
  group by a.patient_id, a.doctor_id
),
resolved as (
  select
    c.id as conversation_id,
    a.id as appointment_id
  from public.conversations c
  join latest_pair_appointments l
    on l.patient_id = c.patient_id
   and l.doctor_id = c.doctor_id
  join public.appointments a
    on a.patient_id = l.patient_id
   and a.doctor_id = l.doctor_id
   and a.appointment_date = l.latest_date
  where c.appointment_id is null
)
update public.conversations c
set appointment_id = r.appointment_id
from resolved r
where c.id = r.conversation_id
  and c.appointment_id is null;

-- Ensure every appointment has a conversation row (idempotent).
insert into public.conversations (patient_id, doctor_id, appointment_id)
select a.patient_id, a.doctor_id, a.id
from public.appointments a
left join public.conversations c on c.appointment_id = a.id
where c.id is null;

create or replace function public.ensure_appointment_conversation(
  p_appointment_id uuid,
  p_actor_id uuid default auth.uid()
)
returns uuid
language plpgsql
security definer
set search_path = public
as $$
declare
  v_patient_id uuid;
  v_doctor_id uuid;
  v_conversation_id uuid;
begin
  if p_actor_id is null then
    raise exception 'Actor is required';
  end if;
  if auth.uid() <> p_actor_id and not public.is_super_admin(auth.uid()) then
    raise exception 'Not allowed';
  end if;

  select a.patient_id, a.doctor_id
  into v_patient_id, v_doctor_id
  from public.appointments a
  where a.id = p_appointment_id;

  if v_patient_id is null or v_doctor_id is null then
    raise exception 'Appointment not found';
  end if;

  if p_actor_id <> v_patient_id
     and p_actor_id <> v_doctor_id
     and not public.is_super_admin(auth.uid()) then
    raise exception 'Not appointment participant';
  end if;

  select c.id
  into v_conversation_id
  from public.conversations c
  where c.appointment_id = p_appointment_id
  limit 1;

  if v_conversation_id is not null then
    return v_conversation_id;
  end if;

  insert into public.conversations (patient_id, doctor_id, appointment_id)
  values (v_patient_id, v_doctor_id, p_appointment_id)
  returning id into v_conversation_id;

  return v_conversation_id;
end;
$$;

grant execute on function public.ensure_appointment_conversation(uuid, uuid) to authenticated;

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
    (
      select m.message_text
      from public.messages m
      where m.conversation_id = c.id
      order by m.created_at desc
      limit 1
    ) as last_message,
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
  where c.patient_id = p_patient_id
    and c.appointment_id is not null
    and (auth.uid() = p_patient_id or public.is_super_admin(auth.uid()))
  order by a.appointment_date desc, c.created_at desc;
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
    (
      select m.message_text
      from public.messages m
      where m.conversation_id = c.id
      order by m.created_at desc
      limit 1
    ) as last_message,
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
  where c.doctor_id = p_doctor_id
    and c.appointment_id is not null
    and (auth.uid() = p_doctor_id or public.is_super_admin(auth.uid()))
  order by a.appointment_date desc, c.created_at desc;
$$;

grant execute on function public.get_patient_conversations_overview(uuid) to authenticated;
grant execute on function public.get_doctor_conversations_overview(uuid) to authenticated;
