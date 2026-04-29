-- ============================================================================
-- MedLink Storage Attachments
-- Creates secure storage buckets and maps scan/lab test records to object paths.
-- ============================================================================

-- 1) Add storage mapping columns without breaking existing file_url usage.
alter table public.lab_tests
  add column if not exists storage_bucket text not null default 'lab-tests-attachments',
  add column if not exists storage_path text;

alter table public.scans
  add column if not exists storage_bucket text not null default 'scan-attachments',
  add column if not exists storage_path text;

-- Guard bucket values for consistency.
do $$
begin
  if not exists (
    select 1 from pg_constraint where conname = 'lab_tests_storage_bucket_check'
  ) then
    alter table public.lab_tests
      add constraint lab_tests_storage_bucket_check
      check (storage_bucket in ('lab-tests-attachments'));
  end if;
end
$$;

do $$
begin
  if not exists (
    select 1 from pg_constraint where conname = 'scans_storage_bucket_check'
  ) then
    alter table public.scans
      add constraint scans_storage_bucket_check
      check (storage_bucket in ('scan-attachments'));
  end if;
end
$$;

create index if not exists idx_lab_tests_storage_path
  on public.lab_tests(storage_bucket, storage_path);

create index if not exists idx_scans_storage_path
  on public.scans(storage_bucket, storage_path);

-- 2) Create private buckets for uploads.
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values
  (
    'scan-attachments',
    'scan-attachments',
    false,
    10485760,
    array['image/png', 'image/jpeg', 'application/pdf']
  ),
  (
    'lab-tests-attachments',
    'lab-tests-attachments',
    false,
    10485760,
    array['image/png', 'image/jpeg', 'application/pdf']
  )
on conflict (id) do update
set
  public = excluded.public,
  file_size_limit = excluded.file_size_limit,
  allowed_mime_types = excluded.allowed_mime_types;

-- 3) Storage object policies (RLS on storage.objects).
-- Access model:
-- - Patient: own records only
-- - Doctor: accessible patient set via helper function
-- - Hospital admin: patient linked via hospital appointments
-- - Super admin: full access
-- - Insert/Update/Delete: doctor assigned on row or super admin

drop policy if exists "medlink_storage_select" on storage.objects;
create policy "medlink_storage_select"
on storage.objects
for select
to authenticated
using (
  bucket_id in ('scan-attachments', 'lab-tests-attachments')
  and (
    public.is_super_admin(auth.uid())
    or exists (
      select 1
      from public.lab_tests lt
      where lt.storage_bucket = storage.objects.bucket_id
        and lt.storage_path = storage.objects.name
        and (
          auth.uid() = lt.patient_id
          or public.can_doctor_access_patient(auth.uid(), lt.patient_id)
          or public.is_hospital_admin_for_patient(auth.uid(), lt.patient_id)
        )
    )
    or exists (
      select 1
      from public.scans s
      where s.storage_bucket = storage.objects.bucket_id
        and s.storage_path = storage.objects.name
        and (
          auth.uid() = s.patient_id
          or public.can_doctor_access_patient(auth.uid(), s.patient_id)
          or public.is_hospital_admin_for_patient(auth.uid(), s.patient_id)
        )
    )
  )
);

drop policy if exists "medlink_storage_insert" on storage.objects;
create policy "medlink_storage_insert"
on storage.objects
for insert
to authenticated
with check (
  bucket_id in ('scan-attachments', 'lab-tests-attachments')
  and (
    public.is_super_admin(auth.uid())
    or exists (
      select 1
      from public.lab_tests lt
      where lt.storage_bucket = storage.objects.bucket_id
        and lt.storage_path = storage.objects.name
        and lt.doctor_id = auth.uid()
    )
    or exists (
      select 1
      from public.scans s
      where s.storage_bucket = storage.objects.bucket_id
        and s.storage_path = storage.objects.name
        and s.doctor_id = auth.uid()
    )
  )
);

drop policy if exists "medlink_storage_update" on storage.objects;
create policy "medlink_storage_update"
on storage.objects
for update
to authenticated
using (
  bucket_id in ('scan-attachments', 'lab-tests-attachments')
  and (
    public.is_super_admin(auth.uid())
    or exists (
      select 1
      from public.lab_tests lt
      where lt.storage_bucket = storage.objects.bucket_id
        and lt.storage_path = storage.objects.name
        and lt.doctor_id = auth.uid()
    )
    or exists (
      select 1
      from public.scans s
      where s.storage_bucket = storage.objects.bucket_id
        and s.storage_path = storage.objects.name
        and s.doctor_id = auth.uid()
    )
  )
)
with check (
  bucket_id in ('scan-attachments', 'lab-tests-attachments')
  and (
    public.is_super_admin(auth.uid())
    or exists (
      select 1
      from public.lab_tests lt
      where lt.storage_bucket = storage.objects.bucket_id
        and lt.storage_path = storage.objects.name
        and lt.doctor_id = auth.uid()
    )
    or exists (
      select 1
      from public.scans s
      where s.storage_bucket = storage.objects.bucket_id
        and s.storage_path = storage.objects.name
        and s.doctor_id = auth.uid()
    )
  )
);

drop policy if exists "medlink_storage_delete" on storage.objects;
create policy "medlink_storage_delete"
on storage.objects
for delete
to authenticated
using (
  bucket_id in ('scan-attachments', 'lab-tests-attachments')
  and (
    public.is_super_admin(auth.uid())
    or exists (
      select 1
      from public.lab_tests lt
      where lt.storage_bucket = storage.objects.bucket_id
        and lt.storage_path = storage.objects.name
        and lt.doctor_id = auth.uid()
    )
    or exists (
      select 1
      from public.scans s
      where s.storage_bucket = storage.objects.bucket_id
        and s.storage_path = storage.objects.name
        and s.doctor_id = auth.uid()
    )
  )
);
