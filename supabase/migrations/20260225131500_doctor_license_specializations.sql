-- Doctor specialization and MOH license upload schema (additive)

create table if not exists public.specializations (
  id uuid primary key default gen_random_uuid(),
  name text not null unique,
  active boolean not null default true,
  created_at timestamptz not null default timezone('utc', now())
);

insert into public.specializations (name)
values
  ('Cardiology'),
  ('Dermatology'),
  ('Endocrinology'),
  ('Family Medicine'),
  ('Gastroenterology'),
  ('General Surgery'),
  ('Internal Medicine'),
  ('Neurology'),
  ('Obstetrics and Gynecology'),
  ('Oncology'),
  ('Orthopedics'),
  ('Ophthalmology'),
  ('Pediatrics'),
  ('Psychiatry'),
  ('Radiology'),
  ('Urology')
on conflict (name) do nothing;

alter table public.doctors
  add column if not exists specialization_id uuid references public.specializations(id) on delete set null,
  add column if not exists moh_license_url text,
  add column if not exists moh_license_storage_bucket text not null default 'doctor-license-attachments',
  add column if not exists moh_license_storage_path text;

do $$
begin
  if not exists (
    select 1 from pg_constraint where conname = 'doctors_license_bucket_check'
  ) then
    alter table public.doctors
      add constraint doctors_license_bucket_check
      check (moh_license_storage_bucket = 'doctor-license-attachments');
  end if;
end
$$;

create index if not exists idx_specializations_active
  on public.specializations(active);

create index if not exists idx_doctors_specialization_id
  on public.doctors(specialization_id);

create index if not exists idx_doctors_license_storage_path
  on public.doctors(moh_license_storage_bucket, moh_license_storage_path);

alter table public.specializations enable row level security;

drop policy if exists specializations_read_active on public.specializations;
create policy specializations_read_active
on public.specializations
for select
to anon, authenticated
using (active = true or public.is_super_admin(auth.uid()));

drop policy if exists specializations_manage_admin on public.specializations;
create policy specializations_manage_admin
on public.specializations
for all
to authenticated
using (public.is_super_admin(auth.uid()))
with check (public.is_super_admin(auth.uid()));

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
