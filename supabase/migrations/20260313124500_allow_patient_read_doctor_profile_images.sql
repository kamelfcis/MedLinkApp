-- Allow authenticated app users to read doctor profile images
-- from the private `profile-images` bucket, while keeping patient
-- private images restricted to owner/super_admin.

drop policy if exists profile_images_select on storage.objects;

create policy profile_images_select
on storage.objects
for select
to authenticated
using (
  bucket_id = 'profile-images'
  and (
    -- Owner can always read their own objects.
    name like auth.uid()::text || '/%'
    -- Super admin full access.
    or public.is_super_admin(auth.uid())
    -- Shared specialization assets.
    or name like '%/specializations/%'
    -- Doctor profile images: first path segment is doctor UUID.
    or (
      split_part(name, '/', 1) ~* '^[0-9a-f]{8}-[0-9a-f]{4}-[1-5][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$'
      and exists (
        select 1
        from public.doctors d
        where d.id = split_part(name, '/', 1)::uuid
      )
    )
  )
);
