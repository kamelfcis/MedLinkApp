-- Normalize legacy doctor profile image values to storage object paths.
-- Example:
--   https://.../storage/v1/object/public/profile-images/<uid>/<file>.jpg
-- becomes:
--   <uid>/<file>.jpg

with normalized as (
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
from normalized n
where d.id = n.id
  and d.profile_image_url is distinct from n.normalized_path;
