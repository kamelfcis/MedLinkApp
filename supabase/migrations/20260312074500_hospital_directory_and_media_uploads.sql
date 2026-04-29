-- Add media columns and hospital browsing RPC for patient appointment flow.

alter table public.specializations
  add column if not exists image_url text;

alter table public.doctors
  add column if not exists profile_image_url text;

alter table public.patients
  add column if not exists profile_image_url text,
  add column if not exists insurance_card_url text;

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values (
  'profile-images',
  'profile-images',
  false,
  5242880,
  array['image/png', 'image/jpeg', 'image/webp']
)
on conflict (id) do update
set
  public = excluded.public,
  file_size_limit = excluded.file_size_limit,
  allowed_mime_types = excluded.allowed_mime_types;

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values (
  'patient-insurance-cards',
  'patient-insurance-cards',
  false,
  10485760,
  array['image/png', 'image/jpeg', 'image/webp', 'application/pdf']
)
on conflict (id) do update
set
  public = excluded.public,
  file_size_limit = excluded.file_size_limit,
  allowed_mime_types = excluded.allowed_mime_types;

drop policy if exists profile_images_select on storage.objects;
create policy profile_images_select
on storage.objects
for select
to authenticated
using (
  bucket_id = 'profile-images'
  and (name like auth.uid()::text || '/%' or public.is_super_admin(auth.uid()))
);

drop policy if exists profile_images_insert on storage.objects;
create policy profile_images_insert
on storage.objects
for insert
to authenticated
with check (
  bucket_id = 'profile-images'
  and (name like auth.uid()::text || '/%' or public.is_super_admin(auth.uid()))
);

drop policy if exists profile_images_update on storage.objects;
create policy profile_images_update
on storage.objects
for update
to authenticated
using (
  bucket_id = 'profile-images'
  and (name like auth.uid()::text || '/%' or public.is_super_admin(auth.uid()))
)
with check (
  bucket_id = 'profile-images'
  and (name like auth.uid()::text || '/%' or public.is_super_admin(auth.uid()))
);

drop policy if exists profile_images_delete on storage.objects;
create policy profile_images_delete
on storage.objects
for delete
to authenticated
using (
  bucket_id = 'profile-images'
  and (name like auth.uid()::text || '/%' or public.is_super_admin(auth.uid()))
);

drop policy if exists patient_insurance_cards_select on storage.objects;
create policy patient_insurance_cards_select
on storage.objects
for select
to authenticated
using (
  bucket_id = 'patient-insurance-cards'
  and (name like auth.uid()::text || '/%' or public.is_super_admin(auth.uid()))
);

drop policy if exists patient_insurance_cards_insert on storage.objects;
create policy patient_insurance_cards_insert
on storage.objects
for insert
to authenticated
with check (
  bucket_id = 'patient-insurance-cards'
  and (name like auth.uid()::text || '/%' or public.is_super_admin(auth.uid()))
);

drop policy if exists patient_insurance_cards_update on storage.objects;
create policy patient_insurance_cards_update
on storage.objects
for update
to authenticated
using (
  bucket_id = 'patient-insurance-cards'
  and (name like auth.uid()::text || '/%' or public.is_super_admin(auth.uid()))
)
with check (
  bucket_id = 'patient-insurance-cards'
  and (name like auth.uid()::text || '/%' or public.is_super_admin(auth.uid()))
);

drop policy if exists patient_insurance_cards_delete on storage.objects;
create policy patient_insurance_cards_delete
on storage.objects
for delete
to authenticated
using (
  bucket_id = 'patient-insurance-cards'
  and (name like auth.uid()::text || '/%' or public.is_super_admin(auth.uid()))
);

create or replace function public.get_hospital_directory(
  search_text text default null,
  specialization_filter uuid default null
)
returns table(
  hospital_id uuid,
  hospital_name text,
  hospital_address text,
  hospital_phone text,
  specialization_id uuid,
  specialization_name text,
  specialization_image_url text,
  doctor_id uuid,
  doctor_name text,
  doctor_image_url text,
  doctor_verified boolean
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
    s.id as specialization_id,
    s.name as specialization_name,
    s.image_url as specialization_image_url,
    d.id as doctor_id,
    p.full_name as doctor_name,
    d.profile_image_url as doctor_image_url,
    d.verified as doctor_verified
  from public.hospitals h
  join public.hospital_doctors hd on hd.hospital_id = h.id
  join public.doctors d on d.id = hd.doctor_id
  join public.profiles p on p.id = d.id
  left join public.specializations s on s.id = d.specialization_id
  where
    (
      public.has_role(auth.uid(), 'patient')
      or public.has_role(auth.uid(), 'doctor')
      or public.is_super_admin(auth.uid())
    )
    and (search_text is null or search_text = '' or h.name ilike '%' || search_text || '%')
    and (specialization_filter is null or d.specialization_id = specialization_filter)
  order by h.name, s.name nulls last, p.full_name;
$$;

grant execute on function public.get_hospital_directory(text, uuid) to authenticated;
