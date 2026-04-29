-- Add doctor profile image to admin_list_signup_doctors RPC.

set check_function_bodies = off;

drop function if exists public.admin_list_signup_doctors(text);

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
  profile_image_url text,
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
    d.profile_image_url,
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
    d.created_at,
    d.profile_image_url
  order by d.created_at desc;
$$;

grant execute on function public.admin_list_signup_doctors(text) to authenticated;
