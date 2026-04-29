-- Super admin hospital CRUD for admin web dashboard.
-- Additive migration: introduces management RPCs without breaking existing APIs.

set check_function_bodies = off;

create or replace function public.admin_list_hospitals_manage(search_text text default null)
returns table (
  hospital_id uuid,
  hospital_name text,
  hospital_address text,
  hospital_phone text,
  doctor_count integer,
  hospital_admin_count integer,
  created_at timestamptz
)
language sql
stable
security definer
set search_path = public
as $$
  select
    h.id as hospital_id,
    h.name as hospital_name,
    h.address as hospital_address,
    h.phone as hospital_phone,
    count(distinct hd.doctor_id)::int as doctor_count,
    count(distinct ha.id)::int as hospital_admin_count,
    h.created_at
  from public.hospitals h
  left join public.hospital_doctors hd on hd.hospital_id = h.id
  left join public.hospital_admins ha on ha.hospital_id = h.id
  where
    public.is_super_admin(auth.uid())
    and (
      search_text is null
      or length(trim(search_text)) = 0
      or h.name ilike '%' || trim(search_text) || '%'
      or coalesce(h.address, '') ilike '%' || trim(search_text) || '%'
      or coalesce(h.phone, '') ilike '%' || trim(search_text) || '%'
    )
  group by h.id, h.name, h.address, h.phone, h.created_at
  order by h.created_at desc;
$$;

create or replace function public.admin_upsert_hospital(
  p_id uuid default null,
  p_name text default null,
  p_address text default null,
  p_phone text default null
)
returns uuid
language plpgsql
security definer
set search_path = public
as $$
declare
  v_name text;
  v_hospital_id uuid;
begin
  if not public.is_super_admin(auth.uid()) then
    raise exception 'Only super_admin can create or update hospitals.';
  end if;

  v_name := trim(coalesce(p_name, ''));
  if v_name = '' then
    raise exception 'Hospital name is required.';
  end if;

  if p_id is null then
    insert into public.hospitals (name, address, phone)
    values (
      v_name,
      nullif(trim(coalesce(p_address, '')), ''),
      nullif(trim(coalesce(p_phone, '')), '')
    )
    returning id into v_hospital_id;
  else
    update public.hospitals
    set
      name = v_name,
      address = nullif(trim(coalesce(p_address, '')), ''),
      phone = nullif(trim(coalesce(p_phone, '')), '')
    where id = p_id;

    if not found then
      raise exception 'Hospital not found.';
    end if;

    v_hospital_id := p_id;
  end if;

  return v_hospital_id;
end;
$$;

create or replace function public.admin_delete_hospital(p_id uuid)
returns boolean
language plpgsql
security definer
set search_path = public
as $$
begin
  if not public.is_super_admin(auth.uid()) then
    raise exception 'Only super_admin can delete hospitals.';
  end if;

  delete from public.hospitals where id = p_id;
  return found;
end;
$$;

grant execute on function public.admin_list_hospitals_manage(text) to authenticated;
grant execute on function public.admin_upsert_hospital(uuid, text, text, text) to authenticated;
grant execute on function public.admin_delete_hospital(uuid) to authenticated;
