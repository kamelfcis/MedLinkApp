-- Admin dashboard enhancements:
-- - Super admin: list all signup doctors
-- - Super admin: assign any doctor to any hospital
-- - Dashboard statistics for super_admin and hospital_admin
-- - Shared hospital listing for assignment UI

set check_function_bodies = off;

create or replace function public.admin_list_signup_doctors(search_text text default null)
returns table (
  doctor_id uuid,
  doctor_name text,
  doctor_email text,
  moh_license_number text,
  specialization_id uuid,
  specialization_name text,
  verified boolean,
  created_at timestamptz,
  assigned_hospitals text,
  assigned_hospitals_count integer
)
language sql
stable
security definer
set search_path = public
as $$
  select
    d.id as doctor_id,
    p.full_name as doctor_name,
    au.email as doctor_email,
    d.moh_license_number,
    d.specialization_id,
    s.name as specialization_name,
    d.verified,
    d.created_at,
    coalesce(string_agg(distinct h.name, ', ' order by h.name), '') as assigned_hospitals,
    count(distinct hd.hospital_id)::int as assigned_hospitals_count
  from public.doctors d
  join public.profiles p on p.id = d.id
  join auth.users au on au.id = d.id
  left join public.specializations s on s.id = d.specialization_id
  left join public.hospital_doctors hd on hd.doctor_id = d.id
  left join public.hospitals h on h.id = hd.hospital_id
  where
    public.is_super_admin(auth.uid())
    and (
      search_text is null
      or length(trim(search_text)) = 0
      or p.full_name ilike '%' || trim(search_text) || '%'
      or au.email ilike '%' || trim(search_text) || '%'
      or coalesce(s.name, '') ilike '%' || trim(search_text) || '%'
      or coalesce(h.name, '') ilike '%' || trim(search_text) || '%'
    )
  group by
    d.id,
    p.full_name,
    au.email,
    d.moh_license_number,
    d.specialization_id,
    s.name,
    d.verified,
    d.created_at
  order by d.created_at desc;
$$;

create or replace function public.admin_list_hospitals()
returns table (
  hospital_id uuid,
  hospital_name text,
  doctor_count integer,
  created_at timestamptz
)
language sql
stable
security definer
set search_path = public
as $$
  with me as (
    select
      public.is_super_admin(auth.uid()) as is_super,
      public.has_role(auth.uid(), 'hospital_admin') as is_hospital_admin
  ),
  my_hospital as (
    select ha.hospital_id
    from public.hospital_admins ha
    where ha.id = auth.uid()
    limit 1
  )
  select
    h.id as hospital_id,
    h.name as hospital_name,
    count(distinct hd.doctor_id)::int as doctor_count,
    h.created_at
  from public.hospitals h
  left join public.hospital_doctors hd on hd.hospital_id = h.id
  cross join me
  left join my_hospital mh on true
  where
    me.is_super
    or (me.is_hospital_admin and h.id = mh.hospital_id)
  group by h.id, h.name, h.created_at
  order by h.name asc;
$$;

create or replace function public.admin_assign_doctor_to_hospital(
  p_doctor_id uuid,
  p_hospital_id uuid
)
returns uuid
language plpgsql
security definer
set search_path = public
as $$
declare
  v_relation_id uuid;
begin
  if not public.is_super_admin(auth.uid()) then
    raise exception 'Only super_admin can assign doctor to selected hospital.';
  end if;

  if not exists (select 1 from public.doctors d where d.id = p_doctor_id) then
    raise exception 'Doctor not found.';
  end if;

  if not exists (select 1 from public.hospitals h where h.id = p_hospital_id) then
    raise exception 'Hospital not found.';
  end if;

  insert into public.hospital_doctors (hospital_id, doctor_id)
  values (p_hospital_id, p_doctor_id)
  on conflict (hospital_id, doctor_id) do update
    set joined_at = excluded.joined_at
  returning id into v_relation_id;

  return v_relation_id;
end;
$$;

create or replace function public.admin_dashboard_stats()
returns table (
  scope text,
  hospital_id uuid,
  hospital_name text,
  total_doctors integer,
  assigned_doctors integer,
  unassigned_doctors integer,
  verified_doctors integer,
  unverified_doctors integer,
  total_hospitals integer,
  total_hospital_admins integer,
  total_specializations integer,
  total_appointments integer,
  recent_doctor_signups_30d integer,
  recent_appointments_30d integer
)
language plpgsql
stable
security definer
set search_path = public
as $$
declare
  v_hospital_id uuid;
  v_hospital_name text;
begin
  if public.is_super_admin(auth.uid()) then
    return query
    select
      'super_admin'::text as scope,
      null::uuid as hospital_id,
      null::text as hospital_name,
      (select count(*)::int from public.doctors) as total_doctors,
      (select count(distinct hd.doctor_id)::int from public.hospital_doctors hd) as assigned_doctors,
      (
        select count(*)::int
        from public.doctors d
        where not exists (
          select 1
          from public.hospital_doctors hd
          where hd.doctor_id = d.id
        )
      ) as unassigned_doctors,
      (select count(*)::int from public.doctors where verified = true) as verified_doctors,
      (select count(*)::int from public.doctors where verified = false) as unverified_doctors,
      (select count(*)::int from public.hospitals) as total_hospitals,
      (select count(*)::int from public.hospital_admins) as total_hospital_admins,
      (select count(*)::int from public.specializations where active = true) as total_specializations,
      (select count(*)::int from public.appointments) as total_appointments,
      (select count(*)::int from public.doctors where created_at >= now() - interval '30 days') as recent_doctor_signups_30d,
      (select count(*)::int from public.appointments where appointment_date >= current_date - interval '30 days') as recent_appointments_30d;
    return;
  end if;

  if not public.has_role(auth.uid(), 'hospital_admin') then
    raise exception 'Only hospital_admin or super_admin can access dashboard stats.';
  end if;

  select ha.hospital_id into v_hospital_id
  from public.hospital_admins ha
  where ha.id = auth.uid()
  limit 1;

  if v_hospital_id is null then
    raise exception 'No hospital linked to this hospital_admin.';
  end if;

  select h.name into v_hospital_name
  from public.hospitals h
  where h.id = v_hospital_id;

  return query
  select
    'hospital_admin'::text as scope,
    v_hospital_id as hospital_id,
    v_hospital_name as hospital_name,
    (
      select count(distinct hd.doctor_id)::int
      from public.hospital_doctors hd
      where hd.hospital_id = v_hospital_id
    ) as total_doctors,
    (
      select count(distinct hd.doctor_id)::int
      from public.hospital_doctors hd
      where hd.hospital_id = v_hospital_id
    ) as assigned_doctors,
    0::int as unassigned_doctors,
    (
      select count(*)::int
      from public.hospital_doctors hd
      join public.doctors d on d.id = hd.doctor_id
      where hd.hospital_id = v_hospital_id
        and d.verified = true
    ) as verified_doctors,
    (
      select count(*)::int
      from public.hospital_doctors hd
      join public.doctors d on d.id = hd.doctor_id
      where hd.hospital_id = v_hospital_id
        and d.verified = false
    ) as unverified_doctors,
    1::int as total_hospitals,
    (
      select count(*)::int
      from public.hospital_admins ha
      where ha.hospital_id = v_hospital_id
    ) as total_hospital_admins,
    (
      select count(distinct d.specialization_id)::int
      from public.hospital_doctors hd
      join public.doctors d on d.id = hd.doctor_id
      where hd.hospital_id = v_hospital_id
        and d.specialization_id is not null
    ) as total_specializations,
    (
      select count(*)::int
      from public.appointments a
      where a.hospital_id = v_hospital_id
    ) as total_appointments,
    (
      select count(*)::int
      from public.hospital_doctors hd
      join public.doctors d on d.id = hd.doctor_id
      where hd.hospital_id = v_hospital_id
        and d.created_at >= now() - interval '30 days'
    ) as recent_doctor_signups_30d,
    (
      select count(*)::int
      from public.appointments a
      where a.hospital_id = v_hospital_id
        and a.appointment_date >= current_date - interval '30 days'
    ) as recent_appointments_30d;
end;
$$;

grant execute on function public.admin_list_signup_doctors(text) to authenticated;
grant execute on function public.admin_list_hospitals() to authenticated;
grant execute on function public.admin_assign_doctor_to_hospital(uuid, uuid) to authenticated;
grant execute on function public.admin_dashboard_stats() to authenticated;
