-- Add specialization filter support for patient hospitals catalog browsing.

create or replace function public.get_hospitals_catalog(
  search_text text default null,
  specialization_filter uuid default null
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
    and (specialization_filter is null or d.specialization_id = specialization_filter)
  group by h.id, h.name, h.address, h.phone
  order by h.name;
$$;

grant execute on function public.get_hospitals_catalog(text, uuid) to authenticated;
