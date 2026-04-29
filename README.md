# MedLink

MedLink is a production-ready Flutter 3.x medical-tech application using:
- Clean Architecture
- Riverpod
- GoRouter
- Supabase Auth + Postgres (RLS)
- Responsive premium UI (dark/light)

## Environment variables (Supabase + URLs)

Secrets are **not** hard-coded in Dart.

1. Copy the repo root [`.env.example`](.env.example) to `.env` in the project root and fill `SUPABASE_*` (and optionally `PUBLIC_PATIENT_PROFILE_BASE_URL`).
2. Run: `flutter run --dart-define-from-file=.env`  
   The bundled `assets/env/app.env.example` is only a template; real secrets stay in your local `.env` (gitignored).

The optional React admin dashboard is **not** included in this repository; keep it in a separate project if you use it.

## Run the app

```bash
flutter pub get
cp .env.example .env   # then edit .env with your Supabase URL + anon key
flutter run --dart-define-from-file=.env
```

## Supabase CLI setup (exact flow)

1) Install/verify CLI:
```bash
npx supabase --version
```

2) Initialize Supabase project locally:
```bash
npx supabase init
```

3) Create migration:
```bash
npx supabase migration new init_medlink_schema
```

4) Replace generated SQL with file contents from:
- `supabase/migrations/20260225_init_medlink_schema.sql`

5) Push schema:
```bash
npx supabase db push
```

## Supabase migration.sql (full content)

```sql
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
```

## Folder structure

```text
lib/
 ├── core/
 │    ├── config/
 │    ├── constants/
 │    ├── errors/
 │    ├── providers/
 │    ├── routing/
 │    ├── storage/
 │    ├── theme/
 │    └── utils/
 ├── features/
 │    ├── auth/
 │    │    ├── data/
 │    │    ├── domain/
 │    │    └── presentation/
 │    ├── onboarding/
 │    │    ├── domain/
 │    │    └── presentation/
 │    └── dashboard/
 │         └── presentation/
 ├── shared/
 │    └── widgets/
 ├── app.dart
 └── main.dart
```

## Diagrams and Sample Data

### Generated diagrams

- PlantUML sources are in:
  - `docs/diagrams/plantuml/01_database_erd.puml`
  - `docs/diagrams/plantuml/02_use_case.puml`
  - `docs/diagrams/plantuml/03_class_architecture.puml`
  - `docs/diagrams/plantuml/04_sequence_signup_login.puml`
  - `docs/diagrams/plantuml/05_activity_auth_flow.puml`
  - `docs/diagrams/plantuml/06_component_system.puml`
  - `docs/diagrams/plantuml/07_deployment.puml`
- Diagram explanation documents:
  - `docs/diagrams/MedLink_Diagrams_Explanation.md`
  - `docs/diagrams/MedLink_Diagrams_Explanation.docx`

### Seed and verification setup

1) Copy environment template:

```bash
copy scripts\\.env.example scripts\\.env
```

2) Edit `scripts/.env` and set:
- `SUPABASE_URL`
- `SUPABASE_ANON_KEY`
- `SUPABASE_SERVICE_ROLE_KEY`

3) Seed auth users only:

```bash
node scripts/seed_auth_users.mjs
```

4) Run full seed for all tables:

```bash
node scripts/run_full_seed.mjs
```

5) Verify register/login and seeded profile integrity:

```bash
node scripts/verify_auth_and_seed.mjs
```

### Seed demo accounts (default passwords)

- `seed.patient1@medlink.app`
- `seed.patient2@medlink.app`
- `seed.doctor1@medlink.app`
- `seed.doctor2@medlink.app`
- `seed.hospital.admin@medlink.app`
- `seed.insurance.admin@medlink.app`
- `seed.corporate.admin@medlink.app`
- `seed.super.admin@medlink.app`

Default password is `MedLink@2026` unless you override it in `scripts/.env`.

## Premium Patient + Doctor pages

### New patient routes

- `AppRoutes.patientAppointments` -> `/patient/appointments`
- `AppRoutes.patientTimeline` -> `/patient/timeline`
- `AppRoutes.patientConversations` -> `/patient/conversations`

### New doctor routes

- `AppRoutes.doctorQueue` -> `/doctor/queue`
- `AppRoutes.doctorConversations` -> `/doctor/conversations`

### Manual test steps (seeded environment)

1) Seed users and data:
```bash
node scripts/run_full_seed.mjs
```

2) Login as patient:
- `seed.patient1@medlink.app` / `MedLink@2026`
- Open:
  - appointments page from dashboard
  - timeline page
  - conversations page

3) Login as doctor:
- `seed.doctor1@medlink.app` / `MedLink@2026`
- Open:
  - queue page
  - care entry form for a patient (diagnosis, prescription, lab, scan)
  - conversations page

## Branded email confirmation (app deep link)

1) Push latest migration and upload logo:
```bash
npx supabase db push
npx supabase storage cp "Medlink logo.png" "ss:///email-assets/medlink-logo.png" --content-type "image/png" --experimental
```

2) In Supabase dashboard:
- Auth -> URL Configuration:
  - **Site URL**: `medlink://login-callback/email-confirmed`
  - **Redirect URLs**: add `medlink://login-callback/email-confirmed`
- Auth -> Templates -> Confirm signup:
  - Paste HTML from `supabase/templates/confirm_signup.html`

3) Rebuild and run app to ensure deep link handlers are active:
```bash
flutter run
```
