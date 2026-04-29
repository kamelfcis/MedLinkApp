-- Doctor/Patient premium cross-flow RPCs.
-- Adds RLS-safe data paths for conversations, read state, and appointment status updates.

create or replace function public.get_patient_conversations_overview(
  p_patient_id uuid
)
returns table(
  id uuid,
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
  left join public.profiles dp on dp.id = c.doctor_id
  where c.patient_id = p_patient_id
    and (auth.uid() = p_patient_id or public.is_super_admin(auth.uid()))
  order by c.created_at desc;
$$;

create or replace function public.get_doctor_conversations_overview(
  p_doctor_id uuid
)
returns table(
  id uuid,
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
  left join public.profiles pp on pp.id = c.patient_id
  where c.doctor_id = p_doctor_id
    and (auth.uid() = p_doctor_id or public.is_super_admin(auth.uid()))
  order by c.created_at desc;
$$;

create or replace function public.mark_conversation_read(
  p_conversation_id uuid,
  p_viewer_id uuid
)
returns bigint
language plpgsql
security definer
set search_path = public
as $$
declare
  v_updated bigint := 0;
begin
  if auth.uid() <> p_viewer_id and not public.is_super_admin(auth.uid()) then
    raise exception 'Not allowed';
  end if;

  if not public.is_conversation_participant(p_viewer_id, p_conversation_id)
     and not public.is_super_admin(auth.uid()) then
    raise exception 'Not a conversation participant';
  end if;

  update public.messages
  set is_read = true
  where conversation_id = p_conversation_id
    and sender_id <> p_viewer_id
    and coalesce(is_read, false) = false;

  get diagnostics v_updated = row_count;
  return v_updated;
end;
$$;

create or replace function public.send_conversation_message(
  p_conversation_id uuid,
  p_sender_id uuid,
  p_message_text text
)
returns uuid
language plpgsql
security definer
set search_path = public
as $$
declare
  v_message_id uuid;
begin
  if trim(coalesce(p_message_text, '')) = '' then
    raise exception 'Message text is required';
  end if;
  if auth.uid() <> p_sender_id and not public.is_super_admin(auth.uid()) then
    raise exception 'Not allowed';
  end if;
  if not public.is_conversation_participant(p_sender_id, p_conversation_id)
     and not public.is_super_admin(auth.uid()) then
    raise exception 'Not a conversation participant';
  end if;

  insert into public.messages (conversation_id, sender_id, message_text, is_read)
  values (p_conversation_id, p_sender_id, p_message_text, false)
  returning id into v_message_id;

  return v_message_id;
end;
$$;

create or replace function public.doctor_update_appointment_status(
  p_appointment_id uuid,
  p_status text
)
returns boolean
language plpgsql
security definer
set search_path = public
as $$
begin
  if p_status not in ('scheduled', 'completed', 'cancelled') then
    raise exception 'Invalid appointment status';
  end if;

  update public.appointments a
  set status = p_status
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
end;
$$;

grant execute on function public.get_patient_conversations_overview(uuid) to authenticated;
grant execute on function public.get_doctor_conversations_overview(uuid) to authenticated;
grant execute on function public.mark_conversation_read(uuid, uuid) to authenticated;
grant execute on function public.send_conversation_message(uuid, uuid, text) to authenticated;
grant execute on function public.doctor_update_appointment_status(uuid, text) to authenticated;
