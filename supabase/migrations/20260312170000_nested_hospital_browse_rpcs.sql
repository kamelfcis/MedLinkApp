-- Hierarchical hospital browse RPCs:
-- 1) hospitals catalog
-- 2) specialties inside selected hospital
-- 3) doctors by selected hospital + specialty

create or replace function public.get_hospitals_catalog(
  search_text text default null
)
returns table(
  hospital_id uuid,
  hospital_name text,
  hospital_address text,
  hospital_phone text,
  specialties_count bigint,
  doctors_count bigint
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
    count(distinct d.specialization_id) filter (where d.specialization_id is not null) as specialties_count,
    count(distinct d.id) as doctors_count
  from public.hospitals h
  left join public.hospital_doctors hd on hd.hospital_id = h.id
  left join public.doctors d on d.id = hd.doctor_id
  where
    (
      public.has_role(auth.uid(), 'patient')
      or public.has_role(auth.uid(), 'doctor')
      or public.is_super_admin(auth.uid())
    )
    and (search_text is null or search_text = '' or h.name ilike '%' || search_text || '%')
  group by h.id, h.name, h.address, h.phone
  order by h.name;
$$;

grant execute on function public.get_hospitals_catalog(text) to authenticated;

create or replace function public.get_hospital_specialties(
  p_hospital_id uuid
)
returns table(
  specialization_id uuid,
  specialization_name text,
  specialization_image_url text,
  doctors_count bigint
)
language sql
stable
security definer
set search_path = public
as $$
  select
    s.id as specialization_id,
    s.name as specialization_name,
    s.image_url as specialization_image_url,
    count(distinct d.id) as doctors_count
  from public.hospital_doctors hd
  join public.doctors d on d.id = hd.doctor_id
  join public.specializations s on s.id = d.specialization_id
  where
    hd.hospital_id = p_hospital_id
    and (
      public.has_role(auth.uid(), 'patient')
      or public.has_role(auth.uid(), 'doctor')
      or public.is_super_admin(auth.uid())
    )
  group by s.id, s.name, s.image_url
  order by s.name;
$$;

grant execute on function public.get_hospital_specialties(uuid) to authenticated;

create or replace function public.get_hospital_doctors_by_specialty(
  p_hospital_id uuid,
  p_specialization_id uuid
)
returns table(
  doctor_id uuid,
  doctor_name text,
  doctor_image_url text,
  doctor_verified boolean,
  specialization_id uuid,
  specialization_name text,
  specialization_image_url text
)
language sql
stable
security definer
set search_path = public
as $$
  select
    d.id as doctor_id,
    p.full_name as doctor_name,
    d.profile_image_url as doctor_image_url,
    d.verified as doctor_verified,
    s.id as specialization_id,
    s.name as specialization_name,
    s.image_url as specialization_image_url
  from public.hospital_doctors hd
  join public.doctors d on d.id = hd.doctor_id
  join public.profiles p on p.id = d.id
  left join public.specializations s on s.id = d.specialization_id
  where
    hd.hospital_id = p_hospital_id
    and d.specialization_id = p_specialization_id
    and (
      public.has_role(auth.uid(), 'patient')
      or public.has_role(auth.uid(), 'doctor')
      or public.is_super_admin(auth.uid())
    )
  order by p.full_name;
$$;

grant execute on function public.get_hospital_doctors_by_specialty(uuid, uuid) to authenticated;
