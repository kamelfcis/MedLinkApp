-- MedLink initial schema
create extension if not exists "pgcrypto";

do $$
begin
  if not exists (select 1 from pg_type where typname = 'user_role') then
    create type public.user_role as enum ('patient', 'doctor');
  end if;
end
$$;

create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  full_name text not null,
  role public.user_role not null,
  created_at timestamptz not null default timezone('utc', now())
);

create table if not exists public.patients (
  id uuid primary key references public.profiles(id) on delete cascade,
  national_id text not null unique,
  qr_code text,
  insurance_provider text,
  created_at timestamptz not null default timezone('utc', now())
);

create table if not exists public.doctors (
  id uuid primary key references public.profiles(id) on delete cascade,
  moh_license_number text not null unique,
  specialization text,
  verified boolean not null default false,
  created_at timestamptz not null default timezone('utc', now())
);

create table if not exists public.medical_records (
  id uuid primary key default gen_random_uuid(),
  patient_id uuid not null references public.patients(id) on delete cascade,
  doctor_id uuid references public.doctors(id) on delete set null,
  diagnosis text,
  notes text,
  created_at timestamptz not null default timezone('utc', now())
);

create index if not exists idx_profiles_role on public.profiles(role);
create index if not exists idx_medical_records_patient on public.medical_records(patient_id);
create index if not exists idx_medical_records_doctor on public.medical_records(doctor_id);

alter table public.profiles enable row level security;
alter table public.patients enable row level security;
alter table public.doctors enable row level security;
alter table public.medical_records enable row level security;

-- Profiles: users can only access their own row
create policy "profiles_select_own"
  on public.profiles
  for select
  using (auth.uid() = id);

create policy "profiles_insert_own"
  on public.profiles
  for insert
  with check (auth.uid() = id);

create policy "profiles_update_own"
  on public.profiles
  for update
  using (auth.uid() = id)
  with check (auth.uid() = id);

-- Patients: patients can access only their own data
create policy "patients_select_own"
  on public.patients
  for select
  using (auth.uid() = id);

create policy "patients_insert_own"
  on public.patients
  for insert
  with check (auth.uid() = id);

create policy "patients_update_own"
  on public.patients
  for update
  using (auth.uid() = id)
  with check (auth.uid() = id);

-- Doctors: doctors can access only their own data
create policy "doctors_select_own"
  on public.doctors
  for select
  using (auth.uid() = id);

create policy "doctors_insert_own"
  on public.doctors
  for insert
  with check (auth.uid() = id);

create policy "doctors_update_own"
  on public.doctors
  for update
  using (auth.uid() = id)
  with check (auth.uid() = id);

-- Medical records:
-- - patient can read own records
-- - doctor can read records assigned to doctor_id
-- - doctor can insert records for existing patients
create policy "medical_records_select_patient"
  on public.medical_records
  for select
  using (auth.uid() = patient_id);

create policy "medical_records_select_doctor"
  on public.medical_records
  for select
  using (auth.uid() = doctor_id);

create policy "medical_records_insert_doctor"
  on public.medical_records
  for insert
  with check (auth.uid() = doctor_id);

create policy "medical_records_update_doctor"
  on public.medical_records
  for update
  using (auth.uid() = doctor_id)
  with check (auth.uid() = doctor_id);
