-- Admin web dashboard RPCs and missing RLS pieces.
-- Additive only. Enables secure super_admin and hospital_admin workflows.

set check_function_bodies = off;

-- ---------------------------------------------------------------------------
-- Missing delete policy for hospital doctor assignments.
-- ---------------------------------------------------------------------------
drop policy if exists hospital_doctors_delete_policy on public.hospital_doctors;
create policy hospital_doctors_delete_policy
on public.hospital_doctors
for delete
to authenticated
using (
  public.is_super_admin(auth.uid())
  or public.is_hospital_admin_for_hospital(auth.uid(), hospital_id)
);

-- ---------------------------------------------------------------------------
-- Session context for admin web app.
-- ---------------------------------------------------------------------------
create or replace function public.admin_get_session_context()
returns table (
  user_id uuid,
  role text,
  hospital_id uuid
)
language sql
stable
security definer
set search_path = public
as $$
  select
    p.id as user_id,
    p.role::text as role,
    ha.hospital_id
  from public.profiles p
  left join public.hospital_admins ha on ha.id = p.id
  where p.id = auth.uid()
    and p.role::text in ('super_admin', 'hospital_admin')
  limit 1;
$$;

-- ---------------------------------------------------------------------------
-- Super admin: specializations CRUD.
-- ---------------------------------------------------------------------------
create or replace function public.admin_list_specializations(search_text text default null)
returns table (
  id uuid,
  name text,
  active boolean,
  image_url text,
  created_at timestamptz
)
language sql
stable
security definer
set search_path = public
as $$
  select s.id, s.name, s.active, s.image_url, s.created_at
  from public.specializations s
  where
    (
      search_text is null
      or length(trim(search_text)) = 0
      or s.name ilike '%' || trim(search_text) || '%'
    )
  order by s.name asc;
$$;

create or replace function public.admin_upsert_specialization(
  p_id uuid default null,
  p_name text default null,
  p_active boolean default true,
  p_image_url text default null
)
returns uuid
language plpgsql
security definer
set search_path = public
as $$
declare
  v_id uuid;
begin
  if not public.is_super_admin(auth.uid()) then
    raise exception 'Only super_admin can manage specializations.';
  end if;

  if p_name is null or length(trim(p_name)) = 0 then
    raise exception 'Specialization name is required.';
  end if;

  if p_id is null then
    insert into public.specializations (name, active, image_url)
    values (trim(p_name), coalesce(p_active, true), nullif(trim(p_image_url), ''))
    returning id into v_id;
  else
    update public.specializations
    set
      name = trim(p_name),
      active = coalesce(p_active, active),
      image_url = coalesce(nullif(trim(p_image_url), ''), image_url)
    where id = p_id
    returning id into v_id;
  end if;

  if v_id is null then
    raise exception 'Specialization was not saved.';
  end if;

  return v_id;
end;
$$;

create or replace function public.admin_delete_specialization(p_id uuid)
returns void
language plpgsql
security definer
set search_path = public
as $$
begin
  if not public.is_super_admin(auth.uid()) then
    raise exception 'Only super_admin can delete specializations.';
  end if;

  if exists (select 1 from public.doctors d where d.specialization_id = p_id) then
    raise exception 'Cannot delete specialization while linked doctors exist.';
  end if;

  delete from public.specializations s where s.id = p_id;
  if not found then
    raise exception 'Specialization not found.';
  end if;
end;
$$;

-- ---------------------------------------------------------------------------
-- Hospital admin: doctor lookup and management in own hospital.
-- ---------------------------------------------------------------------------
create or replace function public.admin_find_doctor_by_email(p_email text)
returns table (
  doctor_id uuid,
  doctor_name text,
  doctor_email text
)
language sql
stable
security definer
set search_path = public
as $$
  select
    d.id as doctor_id,
    p.full_name as doctor_name,
    au.email as doctor_email
  from public.doctors d
  join public.profiles p on p.id = d.id
  join auth.users au on au.id = d.id
  where lower(au.email) = lower(trim(p_email))
    and (
      public.has_role(auth.uid(), 'hospital_admin')
      or public.is_super_admin(auth.uid())
    )
  limit 1;
$$;

create or replace function public.admin_assign_hospital_doctor(p_doctor_id uuid)
returns uuid
language plpgsql
security definer
set search_path = public
as $$
declare
  v_hospital_id uuid;
  v_relation_id uuid;
begin
  if public.is_super_admin(auth.uid()) then
    raise exception 'Super admin should use hospital-admin account for doctor assignment.';
  end if;
  if not public.has_role(auth.uid(), 'hospital_admin') then
    raise exception 'Only hospital_admin can assign doctors.';
  end if;

  select ha.hospital_id into v_hospital_id
  from public.hospital_admins ha
  where ha.id = auth.uid()
  limit 1;

  if v_hospital_id is null then
    raise exception 'No hospital linked to this hospital_admin.';
  end if;

  insert into public.hospital_doctors (hospital_id, doctor_id)
  values (v_hospital_id, p_doctor_id)
  on conflict (hospital_id, doctor_id) do update
    set joined_at = excluded.joined_at
  returning id into v_relation_id;

  return v_relation_id;
end;
$$;

create or replace function public.admin_update_hospital_doctor(
  p_doctor_id uuid,
  p_moh_license_number text default null,
  p_specialization_id uuid default null,
  p_verified boolean default null,
  p_profile_image_url text default null
)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_hospital_id uuid;
begin
  if not public.has_role(auth.uid(), 'hospital_admin') then
    raise exception 'Only hospital_admin can update doctors.';
  end if;

  select ha.hospital_id into v_hospital_id
  from public.hospital_admins ha
  where ha.id = auth.uid()
  limit 1;

  if v_hospital_id is null then
    raise exception 'No hospital linked to this hospital_admin.';
  end if;

  if not exists (
    select 1
    from public.hospital_doctors hd
    where hd.hospital_id = v_hospital_id
      and hd.doctor_id = p_doctor_id
  ) then
    raise exception 'Doctor is not linked to this hospital.';
  end if;

  update public.doctors d
  set
    moh_license_number = coalesce(nullif(trim(p_moh_license_number), ''), d.moh_license_number),
    specialization_id = coalesce(p_specialization_id, d.specialization_id),
    verified = coalesce(p_verified, d.verified),
    profile_image_url = coalesce(nullif(trim(p_profile_image_url), ''), d.profile_image_url)
  where d.id = p_doctor_id;

  if not found then
    raise exception 'Doctor not found.';
  end if;
end;
$$;

create or replace function public.admin_remove_hospital_doctor(p_doctor_id uuid)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_hospital_id uuid;
begin
  if not public.has_role(auth.uid(), 'hospital_admin') then
    raise exception 'Only hospital_admin can remove doctors.';
  end if;

  select ha.hospital_id into v_hospital_id
  from public.hospital_admins ha
  where ha.id = auth.uid()
  limit 1;

  if v_hospital_id is null then
    raise exception 'No hospital linked to this hospital_admin.';
  end if;

  delete from public.hospital_doctors hd
  where hd.hospital_id = v_hospital_id
    and hd.doctor_id = p_doctor_id;

  if not found then
    raise exception 'Doctor link not found for this hospital.';
  end if;
end;
$$;

create or replace function public.admin_list_hospital_doctors(search_text text default null)
returns table (
  doctor_id uuid,
  doctor_name text,
  doctor_email text,
  moh_license_number text,
  specialization_id uuid,
  specialization_name text,
  verified boolean,
  profile_image_url text
)
language sql
stable
security definer
set search_path = public
as $$
  with my_hospital as (
    select ha.hospital_id
    from public.hospital_admins ha
    where ha.id = auth.uid()
    limit 1
  )
  select
    d.id as doctor_id,
    p.full_name as doctor_name,
    au.email as doctor_email,
    d.moh_license_number,
    d.specialization_id,
    s.name as specialization_name,
    d.verified,
    d.profile_image_url
  from public.hospital_doctors hd
  join my_hospital mh on mh.hospital_id = hd.hospital_id
  join public.doctors d on d.id = hd.doctor_id
  join public.profiles p on p.id = d.id
  join auth.users au on au.id = d.id
  left join public.specializations s on s.id = d.specialization_id
  where
    (
      search_text is null
      or length(trim(search_text)) = 0
      or p.full_name ilike '%' || trim(search_text) || '%'
      or au.email ilike '%' || trim(search_text) || '%'
      or coalesce(s.name, '') ilike '%' || trim(search_text) || '%'
    )
    and public.has_role(auth.uid(), 'hospital_admin')
  order by p.full_name asc;
$$;

grant execute on function public.admin_get_session_context() to authenticated;
grant execute on function public.admin_list_specializations(text) to authenticated;
grant execute on function public.admin_upsert_specialization(uuid, text, boolean, text) to authenticated;
grant execute on function public.admin_delete_specialization(uuid) to authenticated;
grant execute on function public.admin_find_doctor_by_email(text) to authenticated;
grant execute on function public.admin_assign_hospital_doctor(uuid) to authenticated;
grant execute on function public.admin_update_hospital_doctor(uuid, text, uuid, boolean, text) to authenticated;
grant execute on function public.admin_remove_hospital_doctor(uuid) to authenticated;
grant execute on function public.admin_list_hospital_doctors(text) to authenticated;
