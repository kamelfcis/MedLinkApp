-- Allow super_admin to access hospital doctors listing RPC.
-- Keeps behavior additive and non-breaking.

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
  with me as (
    select
      auth.uid() as uid,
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
    d.id as doctor_id,
    p.full_name as doctor_name,
    au.email as doctor_email,
    d.moh_license_number,
    d.specialization_id,
    s.name as specialization_name,
    d.verified,
    d.profile_image_url
  from public.hospital_doctors hd
  join public.doctors d on d.id = hd.doctor_id
  join public.profiles p on p.id = d.id
  join auth.users au on au.id = d.id
  left join public.specializations s on s.id = d.specialization_id
  cross join me
  left join my_hospital mh on true
  where
    (
      me.is_super
      or (me.is_hospital_admin and hd.hospital_id = mh.hospital_id)
    )
    and (
      search_text is null
      or length(trim(search_text)) = 0
      or p.full_name ilike '%' || trim(search_text) || '%'
      or au.email ilike '%' || trim(search_text) || '%'
      or coalesce(s.name, '') ilike '%' || trim(search_text) || '%'
    )
  order by p.full_name asc;
$$;

grant execute on function public.admin_list_hospital_doctors(text) to authenticated;
