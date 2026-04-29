-- Cleanup deprecated doctors columns while preserving current signup model.
-- Keep: specialization_id, moh_license_url
-- Remove: specialization, moh_license_storage_bucket, moh_license_storage_path

drop index if exists public.idx_doctors_license_storage_path;

alter table public.doctors
  drop constraint if exists doctors_license_bucket_check;

alter table public.doctors
  drop column if exists specialization,
  drop column if exists moh_license_storage_bucket,
  drop column if exists moh_license_storage_path;

-- Ensure bucket exists for doctor license uploads.
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values (
  'doctor-license-attachments',
  'doctor-license-attachments',
  false,
  10485760,
  array['application/pdf', 'image/png', 'image/jpeg']
)
on conflict (id) do update
set
  public = excluded.public,
  file_size_limit = excluded.file_size_limit,
  allowed_mime_types = excluded.allowed_mime_types;

-- Re-assert secure storage policies using uid-prefixed object path convention.
drop policy if exists doctor_license_storage_select on storage.objects;
create policy doctor_license_storage_select
on storage.objects
for select
to authenticated
using (
  bucket_id = 'doctor-license-attachments'
  and (
    public.is_super_admin(auth.uid())
    or (
      public.has_role(auth.uid(), 'doctor')
      and name like auth.uid()::text || '/%'
    )
  )
);

drop policy if exists doctor_license_storage_insert on storage.objects;
create policy doctor_license_storage_insert
on storage.objects
for insert
to authenticated
with check (
  bucket_id = 'doctor-license-attachments'
  and (
    public.is_super_admin(auth.uid())
    or (
      public.has_role(auth.uid(), 'doctor')
      and name like auth.uid()::text || '/%'
    )
  )
);

drop policy if exists doctor_license_storage_update on storage.objects;
create policy doctor_license_storage_update
on storage.objects
for update
to authenticated
using (
  bucket_id = 'doctor-license-attachments'
  and (
    public.is_super_admin(auth.uid())
    or (
      public.has_role(auth.uid(), 'doctor')
      and name like auth.uid()::text || '/%'
    )
  )
)
with check (
  bucket_id = 'doctor-license-attachments'
  and (
    public.is_super_admin(auth.uid())
    or (
      public.has_role(auth.uid(), 'doctor')
      and name like auth.uid()::text || '/%'
    )
  )
);

drop policy if exists doctor_license_storage_delete on storage.objects;
create policy doctor_license_storage_delete
on storage.objects
for delete
to authenticated
using (
  bucket_id = 'doctor-license-attachments'
  and (
    public.is_super_admin(auth.uid())
    or (
      public.has_role(auth.uid(), 'doctor')
      and name like auth.uid()::text || '/%'
    )
  )
);
