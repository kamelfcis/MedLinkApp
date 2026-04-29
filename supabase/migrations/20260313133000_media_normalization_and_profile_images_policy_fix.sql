-- Fix profile-images read policy for doctor profile paths and
-- normalize legacy media URL values across doctors/patients/specializations.

drop policy if exists profile_images_select on storage.objects;

create policy profile_images_select
on storage.objects
for select
to authenticated
using (
  bucket_id = 'profile-images'
  and (
    -- owner access
    name like auth.uid()::text || '/%'
    -- super admin access
    or public.is_super_admin(auth.uid())
    -- specialization shared assets
    or name like '%/specializations/%'
    -- doctor profile images (safe text match, no uuid cast)
    or exists (
      select 1
      from public.doctors d
      where split_part(storage.objects.name, '/', 1) = d.id::text
    )
  )
);

-- Normalize doctors.profile_image_url
with normalized_doctors as (
  select
    d.id,
    case
      when d.profile_image_url is null or btrim(d.profile_image_url) = '' then d.profile_image_url
      when d.profile_image_url ~* '^https?://' then
        regexp_replace(
          split_part(d.profile_image_url, '?', 1),
          '^.*?/storage/v1/object/(?:public|sign)/profile-images/',
          ''
        )
      when d.profile_image_url like 'profile-images/%' then
        substr(d.profile_image_url, length('profile-images/') + 1)
      else d.profile_image_url
    end as normalized_path
  from public.doctors d
  where d.profile_image_url is not null
    and btrim(d.profile_image_url) <> ''
)
update public.doctors d
set profile_image_url = n.normalized_path
from normalized_doctors n
where d.id = n.id
  and d.profile_image_url is distinct from n.normalized_path;

-- Normalize patients.profile_image_url
with normalized_patients as (
  select
    p.id,
    case
      when p.profile_image_url is null or btrim(p.profile_image_url) = '' then p.profile_image_url
      when p.profile_image_url ~* '^https?://' then
        regexp_replace(
          split_part(p.profile_image_url, '?', 1),
          '^.*?/storage/v1/object/(?:public|sign)/profile-images/',
          ''
        )
      when p.profile_image_url like 'profile-images/%' then
        substr(p.profile_image_url, length('profile-images/') + 1)
      else p.profile_image_url
    end as normalized_path
  from public.patients p
  where p.profile_image_url is not null
    and btrim(p.profile_image_url) <> ''
)
update public.patients p
set profile_image_url = n.normalized_path
from normalized_patients n
where p.id = n.id
  and p.profile_image_url is distinct from n.normalized_path;

-- Normalize specializations.image_url
with normalized_specializations as (
  select
    s.id,
    case
      when s.image_url is null or btrim(s.image_url) = '' then s.image_url
      when s.image_url ~* '^https?://' then
        regexp_replace(
          split_part(s.image_url, '?', 1),
          '^.*?/storage/v1/object/(?:public|sign)/profile-images/',
          ''
        )
      when s.image_url like 'profile-images/%' then
        substr(s.image_url, length('profile-images/') + 1)
      else s.image_url
    end as normalized_path
  from public.specializations s
  where s.image_url is not null
    and btrim(s.image_url) <> ''
)
update public.specializations s
set image_url = n.normalized_path
from normalized_specializations n
where s.id = n.id
  and s.image_url is distinct from n.normalized_path;
