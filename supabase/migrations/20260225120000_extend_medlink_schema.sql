-- ============================================================================
-- MedLink Extended Production Schema
-- Safe, additive migration for healthcare-scale workloads.
-- Does NOT drop or modify existing core tables in a breaking way.
-- ============================================================================

create extension if not exists "pgcrypto";

-- ============================================================================
-- 1) SAFE ENUM EXTENSION
-- Extend existing public.user_role enum without breaking existing values.
-- ============================================================================
do $$
begin
  if not exists (
    select 1
    from pg_enum e
    join pg_type t on t.oid = e.enumtypid
    join pg_namespace n on n.oid = t.typnamespace
    where n.nspname = 'public'
      and t.typname = 'user_role'
      and e.enumlabel = 'hospital_admin'
  ) then
    alter type public.user_role add value 'hospital_admin';
  end if;
end
$$;

do $$
begin
  if not exists (
    select 1
    from pg_enum e
    join pg_type t on t.oid = e.enumtypid
    join pg_namespace n on n.oid = t.typnamespace
    where n.nspname = 'public'
      and t.typname = 'user_role'
      and e.enumlabel = 'insurance_admin'
  ) then
    alter type public.user_role add value 'insurance_admin';
  end if;
end
$$;

do $$
begin
  if not exists (
    select 1
    from pg_enum e
    join pg_type t on t.oid = e.enumtypid
    join pg_namespace n on n.oid = t.typnamespace
    where n.nspname = 'public'
      and t.typname = 'user_role'
      and e.enumlabel = 'corporate_admin'
  ) then
    alter type public.user_role add value 'corporate_admin';
  end if;
end
$$;

do $$
begin
  if not exists (
    select 1
    from pg_enum e
    join pg_type t on t.oid = e.enumtypid
    join pg_namespace n on n.oid = t.typnamespace
    where n.nspname = 'public'
      and t.typname = 'user_role'
      and e.enumlabel = 'super_admin'
  ) then
    alter type public.user_role add value 'super_admin';
  end if;
end
$$;

-- Optional enum for appointment lifecycle.
do $$
begin
  if not exists (select 1 from pg_type where typname = 'appointment_status') then
    create type public.appointment_status as enum ('scheduled', 'completed', 'cancelled');
  end if;
end
$$;

-- ============================================================================
-- 2) ROLE/ACCESS HELPER FUNCTIONS
-- NOTE: created after module tables to avoid dependency ordering failures.
-- ============================================================================

-- ============================================================================
-- 3) PATIENT HEALTH MODULES
-- ============================================================================
create table if not exists public.allergies (
  id uuid primary key default gen_random_uuid(),
  patient_id uuid not null references public.patients(id) on delete cascade,
  allergen_name text not null,
  reaction text,
  severity text,
  created_at timestamptz not null default timezone('utc', now())
);

create table if not exists public.chronic_conditions (
  id uuid primary key default gen_random_uuid(),
  patient_id uuid not null references public.patients(id) on delete cascade,
  condition_name text not null,
  notes text,
  diagnosed_at date,
  created_at timestamptz not null default timezone('utc', now())
);

create table if not exists public.lab_tests (
  id uuid primary key default gen_random_uuid(),
  patient_id uuid not null references public.patients(id) on delete cascade,
  doctor_id uuid references public.doctors(id) on delete set null,
  test_name text not null,
  result_value text,
  normal_range text,
  unit text,
  file_url text,
  test_date date,
  created_at timestamptz not null default timezone('utc', now())
);

create table if not exists public.scans (
  id uuid primary key default gen_random_uuid(),
  patient_id uuid not null references public.patients(id) on delete cascade,
  doctor_id uuid references public.doctors(id) on delete set null,
  scan_type text not null,
  file_url text not null,
  notes text,
  scan_date date,
  created_at timestamptz not null default timezone('utc', now())
);

create table if not exists public.prescriptions (
  id uuid primary key default gen_random_uuid(),
  patient_id uuid not null references public.patients(id) on delete cascade,
  doctor_id uuid references public.doctors(id) on delete set null,
  medication_name text not null,
  dosage text,
  duration text,
  instructions text,
  created_at timestamptz not null default timezone('utc', now())
);

create table if not exists public.appointments (
  id uuid primary key default gen_random_uuid(),
  patient_id uuid not null references public.patients(id) on delete cascade,
  doctor_id uuid not null references public.doctors(id) on delete cascade,
  hospital_id uuid,
  appointment_date timestamptz not null,
  status public.appointment_status not null default 'scheduled',
  notes text,
  created_at timestamptz not null default timezone('utc', now())
);

-- ============================================================================
-- 4) CHAT SYSTEM
-- ============================================================================
create table if not exists public.conversations (
  id uuid primary key default gen_random_uuid(),
  patient_id uuid not null references public.patients(id) on delete cascade,
  doctor_id uuid not null references public.doctors(id) on delete cascade,
  created_at timestamptz not null default timezone('utc', now()),
  unique (patient_id, doctor_id)
);

create table if not exists public.messages (
  id uuid primary key default gen_random_uuid(),
  conversation_id uuid not null references public.conversations(id) on delete cascade,
  sender_id uuid not null references public.profiles(id) on delete cascade,
  message_text text not null,
  attachment_url text,
  is_read boolean not null default false,
  created_at timestamptz not null default timezone('utc', now())
);

-- ============================================================================
-- 5) HOSPITAL MODULE
-- ============================================================================
create table if not exists public.hospitals (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  address text,
  phone text,
  created_at timestamptz not null default timezone('utc', now())
);

do $$
begin
  if not exists (
    select 1
    from pg_constraint
    where conname = 'appointments_hospital_id_fkey'
  ) then
    alter table public.appointments
      add constraint appointments_hospital_id_fkey
      foreign key (hospital_id)
      references public.hospitals(id)
      on delete set null;
  end if;
end
$$;

create table if not exists public.hospital_admins (
  id uuid primary key references public.profiles(id) on delete cascade,
  hospital_id uuid not null references public.hospitals(id) on delete cascade,
  created_at timestamptz not null default timezone('utc', now()),
  unique (id, hospital_id)
);

create table if not exists public.hospital_doctors (
  id uuid primary key default gen_random_uuid(),
  hospital_id uuid not null references public.hospitals(id) on delete cascade,
  doctor_id uuid not null references public.doctors(id) on delete cascade,
  joined_at timestamptz not null default timezone('utc', now()),
  unique (hospital_id, doctor_id)
);

-- ============================================================================
-- 6) INSURANCE MODULE
-- ============================================================================
create table if not exists public.insurance_companies (
  id uuid primary key default gen_random_uuid(),
  name text not null unique,
  contact_email text,
  phone text,
  created_at timestamptz not null default timezone('utc', now())
);

create table if not exists public.patient_insurance (
  id uuid primary key default gen_random_uuid(),
  patient_id uuid not null references public.patients(id) on delete cascade,
  insurance_company_id uuid not null references public.insurance_companies(id) on delete cascade,
  policy_number text not null,
  coverage_details text,
  active boolean not null default true,
  created_at timestamptz not null default timezone('utc', now()),
  unique (patient_id, insurance_company_id, policy_number)
);

-- ============================================================================
-- 7) CORPORATE MODULE (B2B)
-- ============================================================================
create table if not exists public.corporates (
  id uuid primary key default gen_random_uuid(),
  company_name text not null unique,
  contact_email text,
  created_at timestamptz not null default timezone('utc', now())
);

create table if not exists public.corporate_employees (
  id uuid primary key default gen_random_uuid(),
  corporate_id uuid not null references public.corporates(id) on delete cascade,
  patient_id uuid not null references public.patients(id) on delete cascade,
  employee_code text not null,
  created_at timestamptz not null default timezone('utc', now()),
  unique (corporate_id, employee_code),
  unique (corporate_id, patient_id)
);

-- ============================================================================
-- 8) ROLE/ACCESS HELPER FUNCTIONS
-- SECURITY DEFINER is used to centralize role checks. Search path is pinned.
-- ============================================================================
create or replace function public.is_super_admin(uid uuid)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1
    from public.profiles p
    where p.id = uid
      and p.role::text = 'super_admin'
  );
$$;

create or replace function public.has_role(uid uuid, required_role text)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1
    from public.profiles p
    where p.id = uid
      and p.role::text = required_role
  );
$$;

create or replace function public.can_doctor_access_patient(uid uuid, p_patient_id uuid)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1
    from public.medical_records mr
    where mr.doctor_id = uid
      and mr.patient_id = p_patient_id
  )
  or exists (
    select 1
    from public.conversations c
    where c.doctor_id = uid
      and c.patient_id = p_patient_id
  )
  or exists (
    select 1
    from public.appointments a
    where a.doctor_id = uid
      and a.patient_id = p_patient_id
  );
$$;

create or replace function public.is_hospital_admin_for_patient(uid uuid, p_patient_id uuid)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1
    from public.hospital_admins ha
    join public.appointments a on a.hospital_id = ha.hospital_id
    where ha.id = uid
      and a.patient_id = p_patient_id
  );
$$;

create or replace function public.is_hospital_admin_for_hospital(uid uuid, p_hospital_id uuid)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1
    from public.hospital_admins ha
    where ha.id = uid
      and ha.hospital_id = p_hospital_id
  );
$$;

create or replace function public.is_conversation_participant(uid uuid, p_conversation_id uuid)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1
    from public.conversations c
    where c.id = p_conversation_id
      and (c.patient_id = uid or c.doctor_id = uid)
  );
$$;

-- ============================================================================
-- 9) PERFORMANCE INDEXES
-- Covers patient_id, doctor_id, hospital_id, conversation_id, created_at.
-- ============================================================================
create index if not exists idx_allergies_patient_id on public.allergies(patient_id);
create index if not exists idx_allergies_created_at on public.allergies(created_at desc);

create index if not exists idx_chronic_conditions_patient_id on public.chronic_conditions(patient_id);
create index if not exists idx_chronic_conditions_created_at on public.chronic_conditions(created_at desc);

create index if not exists idx_lab_tests_patient_id on public.lab_tests(patient_id);
create index if not exists idx_lab_tests_doctor_id on public.lab_tests(doctor_id);
create index if not exists idx_lab_tests_created_at on public.lab_tests(created_at desc);

create index if not exists idx_scans_patient_id on public.scans(patient_id);
create index if not exists idx_scans_doctor_id on public.scans(doctor_id);
create index if not exists idx_scans_created_at on public.scans(created_at desc);

create index if not exists idx_prescriptions_patient_id on public.prescriptions(patient_id);
create index if not exists idx_prescriptions_doctor_id on public.prescriptions(doctor_id);
create index if not exists idx_prescriptions_created_at on public.prescriptions(created_at desc);

create index if not exists idx_appointments_patient_id on public.appointments(patient_id);
create index if not exists idx_appointments_doctor_id on public.appointments(doctor_id);
create index if not exists idx_appointments_hospital_id on public.appointments(hospital_id);
create index if not exists idx_appointments_created_at on public.appointments(created_at desc);
create index if not exists idx_appointments_date on public.appointments(appointment_date);

create index if not exists idx_conversations_patient_id on public.conversations(patient_id);
create index if not exists idx_conversations_doctor_id on public.conversations(doctor_id);
create index if not exists idx_conversations_created_at on public.conversations(created_at desc);

create index if not exists idx_messages_conversation_id on public.messages(conversation_id);
create index if not exists idx_messages_sender_id on public.messages(sender_id);
create index if not exists idx_messages_created_at on public.messages(created_at desc);

create index if not exists idx_hospital_admins_hospital_id on public.hospital_admins(hospital_id);
create index if not exists idx_hospital_admins_created_at on public.hospital_admins(created_at desc);

create index if not exists idx_hospital_doctors_hospital_id on public.hospital_doctors(hospital_id);
create index if not exists idx_hospital_doctors_doctor_id on public.hospital_doctors(doctor_id);
create index if not exists idx_hospital_doctors_joined_at on public.hospital_doctors(joined_at desc);

create index if not exists idx_patient_insurance_patient_id on public.patient_insurance(patient_id);
create index if not exists idx_patient_insurance_company_id on public.patient_insurance(insurance_company_id);
create index if not exists idx_patient_insurance_created_at on public.patient_insurance(created_at desc);
create index if not exists idx_patient_insurance_active on public.patient_insurance(active);

create index if not exists idx_corporate_employees_corporate_id on public.corporate_employees(corporate_id);
create index if not exists idx_corporate_employees_patient_id on public.corporate_employees(patient_id);
create index if not exists idx_corporate_employees_created_at on public.corporate_employees(created_at desc);

-- ============================================================================
-- 10) ENABLE RLS ON ALL NEW TABLES
-- ============================================================================
alter table public.allergies enable row level security;
alter table public.chronic_conditions enable row level security;
alter table public.lab_tests enable row level security;
alter table public.scans enable row level security;
alter table public.prescriptions enable row level security;
alter table public.appointments enable row level security;
alter table public.conversations enable row level security;
alter table public.messages enable row level security;
alter table public.hospitals enable row level security;
alter table public.hospital_admins enable row level security;
alter table public.hospital_doctors enable row level security;
alter table public.insurance_companies enable row level security;
alter table public.patient_insurance enable row level security;
alter table public.corporates enable row level security;
alter table public.corporate_employees enable row level security;

-- ============================================================================
-- 11) RLS POLICIES
-- Strict role-based access with auth.uid() and EXISTS checks.
-- ============================================================================

-- ---------------------------
-- ALLERGIES
-- ---------------------------
drop policy if exists allergies_select_policy on public.allergies;
create policy allergies_select_policy
on public.allergies
for select
using (
  auth.uid() = patient_id
  or public.is_super_admin(auth.uid())
  or public.can_doctor_access_patient(auth.uid(), patient_id)
  or public.is_hospital_admin_for_patient(auth.uid(), patient_id)
);

drop policy if exists allergies_insert_policy on public.allergies;
create policy allergies_insert_policy
on public.allergies
for insert
with check (
  auth.uid() = patient_id
  or public.is_super_admin(auth.uid())
);

drop policy if exists allergies_update_policy on public.allergies;
create policy allergies_update_policy
on public.allergies
for update
using (
  auth.uid() = patient_id
  or public.is_super_admin(auth.uid())
)
with check (
  auth.uid() = patient_id
  or public.is_super_admin(auth.uid())
);

-- ---------------------------
-- CHRONIC CONDITIONS
-- ---------------------------
drop policy if exists chronic_conditions_select_policy on public.chronic_conditions;
create policy chronic_conditions_select_policy
on public.chronic_conditions
for select
using (
  auth.uid() = patient_id
  or public.is_super_admin(auth.uid())
  or public.can_doctor_access_patient(auth.uid(), patient_id)
  or public.is_hospital_admin_for_patient(auth.uid(), patient_id)
);

drop policy if exists chronic_conditions_insert_policy on public.chronic_conditions;
create policy chronic_conditions_insert_policy
on public.chronic_conditions
for insert
with check (
  auth.uid() = patient_id
  or public.is_super_admin(auth.uid())
);

drop policy if exists chronic_conditions_update_policy on public.chronic_conditions;
create policy chronic_conditions_update_policy
on public.chronic_conditions
for update
using (
  auth.uid() = patient_id
  or public.is_super_admin(auth.uid())
)
with check (
  auth.uid() = patient_id
  or public.is_super_admin(auth.uid())
);

-- ---------------------------
-- LAB TESTS
-- ---------------------------
drop policy if exists lab_tests_select_policy on public.lab_tests;
create policy lab_tests_select_policy
on public.lab_tests
for select
using (
  auth.uid() = patient_id
  or public.is_super_admin(auth.uid())
  or public.can_doctor_access_patient(auth.uid(), patient_id)
  or public.is_hospital_admin_for_patient(auth.uid(), patient_id)
);

drop policy if exists lab_tests_insert_policy on public.lab_tests;
create policy lab_tests_insert_policy
on public.lab_tests
for insert
with check (
  (doctor_id = auth.uid() and public.has_role(auth.uid(), 'doctor'))
  or public.is_super_admin(auth.uid())
);

drop policy if exists lab_tests_update_policy on public.lab_tests;
create policy lab_tests_update_policy
on public.lab_tests
for update
using (
  (doctor_id = auth.uid() and public.has_role(auth.uid(), 'doctor'))
  or public.is_super_admin(auth.uid())
)
with check (
  (doctor_id = auth.uid() and public.has_role(auth.uid(), 'doctor'))
  or public.is_super_admin(auth.uid())
);

-- ---------------------------
-- SCANS
-- ---------------------------
drop policy if exists scans_select_policy on public.scans;
create policy scans_select_policy
on public.scans
for select
using (
  auth.uid() = patient_id
  or public.is_super_admin(auth.uid())
  or public.can_doctor_access_patient(auth.uid(), patient_id)
  or public.is_hospital_admin_for_patient(auth.uid(), patient_id)
);

drop policy if exists scans_insert_policy on public.scans;
create policy scans_insert_policy
on public.scans
for insert
with check (
  (doctor_id = auth.uid() and public.has_role(auth.uid(), 'doctor'))
  or public.is_super_admin(auth.uid())
);

drop policy if exists scans_update_policy on public.scans;
create policy scans_update_policy
on public.scans
for update
using (
  (doctor_id = auth.uid() and public.has_role(auth.uid(), 'doctor'))
  or public.is_super_admin(auth.uid())
)
with check (
  (doctor_id = auth.uid() and public.has_role(auth.uid(), 'doctor'))
  or public.is_super_admin(auth.uid())
);

-- ---------------------------
-- PRESCRIPTIONS
-- ---------------------------
drop policy if exists prescriptions_select_policy on public.prescriptions;
create policy prescriptions_select_policy
on public.prescriptions
for select
using (
  auth.uid() = patient_id
  or public.is_super_admin(auth.uid())
  or public.can_doctor_access_patient(auth.uid(), patient_id)
  or public.is_hospital_admin_for_patient(auth.uid(), patient_id)
);

drop policy if exists prescriptions_insert_policy on public.prescriptions;
create policy prescriptions_insert_policy
on public.prescriptions
for insert
with check (
  (doctor_id = auth.uid() and public.has_role(auth.uid(), 'doctor'))
  or public.is_super_admin(auth.uid())
);

drop policy if exists prescriptions_update_policy on public.prescriptions;
create policy prescriptions_update_policy
on public.prescriptions
for update
using (
  (doctor_id = auth.uid() and public.has_role(auth.uid(), 'doctor'))
  or public.is_super_admin(auth.uid())
)
with check (
  (doctor_id = auth.uid() and public.has_role(auth.uid(), 'doctor'))
  or public.is_super_admin(auth.uid())
);

-- ---------------------------
-- APPOINTMENTS
-- ---------------------------
drop policy if exists appointments_select_policy on public.appointments;
create policy appointments_select_policy
on public.appointments
for select
using (
  auth.uid() = patient_id
  or auth.uid() = doctor_id
  or public.is_super_admin(auth.uid())
  or (hospital_id is not null and public.is_hospital_admin_for_hospital(auth.uid(), hospital_id))
);

drop policy if exists appointments_insert_policy on public.appointments;
create policy appointments_insert_policy
on public.appointments
for insert
with check (
  auth.uid() = patient_id
  or auth.uid() = doctor_id
  or public.is_super_admin(auth.uid())
);

drop policy if exists appointments_update_policy on public.appointments;
create policy appointments_update_policy
on public.appointments
for update
using (
  auth.uid() = patient_id
  or auth.uid() = doctor_id
  or public.is_super_admin(auth.uid())
  or (hospital_id is not null and public.is_hospital_admin_for_hospital(auth.uid(), hospital_id))
)
with check (
  auth.uid() = patient_id
  or auth.uid() = doctor_id
  or public.is_super_admin(auth.uid())
  or (hospital_id is not null and public.is_hospital_admin_for_hospital(auth.uid(), hospital_id))
);

-- ---------------------------
-- CONVERSATIONS
-- Only patient and assigned doctor can access.
-- ---------------------------
drop policy if exists conversations_select_policy on public.conversations;
create policy conversations_select_policy
on public.conversations
for select
using (
  auth.uid() = patient_id
  or auth.uid() = doctor_id
  or public.is_super_admin(auth.uid())
);

drop policy if exists conversations_insert_policy on public.conversations;
create policy conversations_insert_policy
on public.conversations
for insert
with check (
  (auth.uid() = patient_id and public.has_role(auth.uid(), 'patient'))
  or (auth.uid() = doctor_id and public.has_role(auth.uid(), 'doctor'))
  or public.is_super_admin(auth.uid())
);

drop policy if exists conversations_update_policy on public.conversations;
create policy conversations_update_policy
on public.conversations
for update
using (
  auth.uid() = patient_id
  or auth.uid() = doctor_id
  or public.is_super_admin(auth.uid())
)
with check (
  auth.uid() = patient_id
  or auth.uid() = doctor_id
  or public.is_super_admin(auth.uid())
);

-- ---------------------------
-- MESSAGES
-- Only conversation participants can read/send/update.
-- ---------------------------
drop policy if exists messages_select_policy on public.messages;
create policy messages_select_policy
on public.messages
for select
using (
  public.is_conversation_participant(auth.uid(), conversation_id)
  or public.is_super_admin(auth.uid())
);

drop policy if exists messages_insert_policy on public.messages;
create policy messages_insert_policy
on public.messages
for insert
with check (
  sender_id = auth.uid()
  and (
    public.is_conversation_participant(auth.uid(), conversation_id)
    or public.is_super_admin(auth.uid())
  )
);

drop policy if exists messages_update_policy on public.messages;
create policy messages_update_policy
on public.messages
for update
using (
  public.is_conversation_participant(auth.uid(), conversation_id)
  or public.is_super_admin(auth.uid())
)
with check (
  public.is_conversation_participant(auth.uid(), conversation_id)
  or public.is_super_admin(auth.uid())
);

-- ---------------------------
-- HOSPITALS
-- ---------------------------
drop policy if exists hospitals_select_policy on public.hospitals;
create policy hospitals_select_policy
on public.hospitals
for select
using (
  public.is_super_admin(auth.uid())
  or public.is_hospital_admin_for_hospital(auth.uid(), id)
);

drop policy if exists hospitals_insert_policy on public.hospitals;
create policy hospitals_insert_policy
on public.hospitals
for insert
with check (public.is_super_admin(auth.uid()));

drop policy if exists hospitals_update_policy on public.hospitals;
create policy hospitals_update_policy
on public.hospitals
for update
using (public.is_super_admin(auth.uid()))
with check (public.is_super_admin(auth.uid()));

-- ---------------------------
-- HOSPITAL_ADMINS
-- ---------------------------
drop policy if exists hospital_admins_select_policy on public.hospital_admins;
create policy hospital_admins_select_policy
on public.hospital_admins
for select
using (
  auth.uid() = id
  or public.is_super_admin(auth.uid())
  or public.is_hospital_admin_for_hospital(auth.uid(), hospital_id)
);

drop policy if exists hospital_admins_insert_policy on public.hospital_admins;
create policy hospital_admins_insert_policy
on public.hospital_admins
for insert
with check (public.is_super_admin(auth.uid()));

drop policy if exists hospital_admins_update_policy on public.hospital_admins;
create policy hospital_admins_update_policy
on public.hospital_admins
for update
using (public.is_super_admin(auth.uid()))
with check (public.is_super_admin(auth.uid()));

-- ---------------------------
-- HOSPITAL_DOCTORS
-- ---------------------------
drop policy if exists hospital_doctors_select_policy on public.hospital_doctors;
create policy hospital_doctors_select_policy
on public.hospital_doctors
for select
using (
  public.is_super_admin(auth.uid())
  or public.is_hospital_admin_for_hospital(auth.uid(), hospital_id)
  or auth.uid() = doctor_id
);

drop policy if exists hospital_doctors_insert_policy on public.hospital_doctors;
create policy hospital_doctors_insert_policy
on public.hospital_doctors
for insert
with check (
  public.is_super_admin(auth.uid())
  or public.is_hospital_admin_for_hospital(auth.uid(), hospital_id)
);

drop policy if exists hospital_doctors_update_policy on public.hospital_doctors;
create policy hospital_doctors_update_policy
on public.hospital_doctors
for update
using (
  public.is_super_admin(auth.uid())
  or public.is_hospital_admin_for_hospital(auth.uid(), hospital_id)
)
with check (
  public.is_super_admin(auth.uid())
  or public.is_hospital_admin_for_hospital(auth.uid(), hospital_id)
);

-- ---------------------------
-- INSURANCE_COMPANIES
-- ---------------------------
drop policy if exists insurance_companies_select_policy on public.insurance_companies;
create policy insurance_companies_select_policy
on public.insurance_companies
for select
using (
  public.has_role(auth.uid(), 'insurance_admin')
  or public.is_super_admin(auth.uid())
);

drop policy if exists insurance_companies_insert_policy on public.insurance_companies;
create policy insurance_companies_insert_policy
on public.insurance_companies
for insert
with check (
  public.has_role(auth.uid(), 'insurance_admin')
  or public.is_super_admin(auth.uid())
);

drop policy if exists insurance_companies_update_policy on public.insurance_companies;
create policy insurance_companies_update_policy
on public.insurance_companies
for update
using (
  public.has_role(auth.uid(), 'insurance_admin')
  or public.is_super_admin(auth.uid())
)
with check (
  public.has_role(auth.uid(), 'insurance_admin')
  or public.is_super_admin(auth.uid())
);

-- ---------------------------
-- PATIENT_INSURANCE
-- Insurance admin can read this module; patient can read own policy.
-- ---------------------------
drop policy if exists patient_insurance_select_policy on public.patient_insurance;
create policy patient_insurance_select_policy
on public.patient_insurance
for select
using (
  auth.uid() = patient_id
  or public.has_role(auth.uid(), 'insurance_admin')
  or public.is_super_admin(auth.uid())
);

drop policy if exists patient_insurance_insert_policy on public.patient_insurance;
create policy patient_insurance_insert_policy
on public.patient_insurance
for insert
with check (
  public.has_role(auth.uid(), 'insurance_admin')
  or public.is_super_admin(auth.uid())
);

drop policy if exists patient_insurance_update_policy on public.patient_insurance;
create policy patient_insurance_update_policy
on public.patient_insurance
for update
using (
  public.has_role(auth.uid(), 'insurance_admin')
  or public.is_super_admin(auth.uid())
)
with check (
  public.has_role(auth.uid(), 'insurance_admin')
  or public.is_super_admin(auth.uid())
);

-- ---------------------------
-- CORPORATES
-- ---------------------------
drop policy if exists corporates_select_policy on public.corporates;
create policy corporates_select_policy
on public.corporates
for select
using (
  public.has_role(auth.uid(), 'corporate_admin')
  or public.is_super_admin(auth.uid())
);

drop policy if exists corporates_insert_policy on public.corporates;
create policy corporates_insert_policy
on public.corporates
for insert
with check (
  public.has_role(auth.uid(), 'corporate_admin')
  or public.is_super_admin(auth.uid())
);

drop policy if exists corporates_update_policy on public.corporates;
create policy corporates_update_policy
on public.corporates
for update
using (
  public.has_role(auth.uid(), 'corporate_admin')
  or public.is_super_admin(auth.uid())
)
with check (
  public.has_role(auth.uid(), 'corporate_admin')
  or public.is_super_admin(auth.uid())
);

-- ---------------------------
-- CORPORATE_EMPLOYEES
-- ---------------------------
drop policy if exists corporate_employees_select_policy on public.corporate_employees;
create policy corporate_employees_select_policy
on public.corporate_employees
for select
using (
  auth.uid() = patient_id
  or public.has_role(auth.uid(), 'corporate_admin')
  or public.is_super_admin(auth.uid())
);

drop policy if exists corporate_employees_insert_policy on public.corporate_employees;
create policy corporate_employees_insert_policy
on public.corporate_employees
for insert
with check (
  public.has_role(auth.uid(), 'corporate_admin')
  or public.is_super_admin(auth.uid())
);

drop policy if exists corporate_employees_update_policy on public.corporate_employees;
create policy corporate_employees_update_policy
on public.corporate_employees
for update
using (
  public.has_role(auth.uid(), 'corporate_admin')
  or public.is_super_admin(auth.uid())
)
with check (
  public.has_role(auth.uid(), 'corporate_admin')
  or public.is_super_admin(auth.uid())
);
