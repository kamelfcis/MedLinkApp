-- Allow authenticated users (including patients) to read specialization images
-- stored in the shared `profile-images` bucket under `.../specializations/...`.
-- Keeps existing owner/super-admin access and adds scoped read for this folder only.

drop policy if exists profile_images_select on storage.objects;
create policy profile_images_select
on storage.objects
for select
to authenticated
using (
  bucket_id = 'profile-images'
  and (
    name like auth.uid()::text || '/%'
    or public.is_super_admin(auth.uid())
    or name like '%/specializations/%'
  )
);
