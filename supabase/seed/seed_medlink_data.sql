-- MedLink sample data seed (domain tables)
-- Prerequisite: auth users exist for the seed emails below.

with users_map as (
  select
    max(id) filter (where email = 'seed.patient1@medlink.app') as patient1_id,
    max(id) filter (where email = 'seed.patient2@medlink.app') as patient2_id,
    max(id) filter (where email = 'seed.doctor1@medlink.app') as doctor1_id,
    max(id) filter (where email = 'seed.doctor2@medlink.app') as doctor2_id,
    max(id) filter (where email = 'seed.hospital.admin@medlink.app') as hospital_admin_id,
    max(id) filter (where email = 'seed.insurance.admin@medlink.app') as insurance_admin_id,
    max(id) filter (where email = 'seed.corporate.admin@medlink.app') as corporate_admin_id,
    max(id) filter (where email = 'seed.super.admin@medlink.app') as super_admin_id
  from auth.users
)
insert into public.profiles (id, full_name, role, phone_number)
select patient1_id, 'Seed Patient One', 'patient', '+201000000001' from users_map
union all
select patient2_id, 'Seed Patient Two', 'patient', '+201000000002' from users_map
union all
select doctor1_id, 'Seed Doctor One', 'doctor', '+201000000003' from users_map
union all
select doctor2_id, 'Seed Doctor Two', 'doctor', '+201000000004' from users_map
union all
select hospital_admin_id, 'Seed Hospital Admin', 'hospital_admin', '+201000000005' from users_map
union all
select insurance_admin_id, 'Seed Insurance Admin', 'insurance_admin', '+201000000006' from users_map
union all
select corporate_admin_id, 'Seed Corporate Admin', 'corporate_admin', '+201000000007' from users_map
union all
select super_admin_id, 'Seed Super Admin', 'super_admin', '+201000000008' from users_map
on conflict (id) do update
set
  full_name = excluded.full_name,
  role = excluded.role,
  phone_number = excluded.phone_number;

insert into public.patients (id, national_id, qr_code, insurance_provider)
select patient1_id, 'P0010000000001', 'ML-SEEDP001', 'Aman Insurance' from users_map
union all
select patient2_id, 'P0010000000002', 'ML-SEEDP002', 'Shield Health' from users_map
on conflict (id) do update
set
  national_id = excluded.national_id,
  qr_code = excluded.qr_code,
  insurance_provider = excluded.insurance_provider;

insert into public.hospitals (id, name, address, phone)
values
  ('f2165e47-a9a9-4db0-9f66-d0df4d95d501', 'City Care Hospital', 'Cairo, Nasr City', '+20220000001'),
  ('5914535a-f95a-4ca1-bf74-e3d6a7ac0102', 'Green Valley Hospital', 'Giza, Sheikh Zayed', '+20220000002')
on conflict (id) do update
set
  name = excluded.name,
  address = excluded.address,
  phone = excluded.phone;

insert into public.insurance_companies (id, name, contact_email, phone)
values
  ('25e9f225-4a9a-4210-bb39-a02e19ed1e01', 'Aman Insurance', 'contact@aman.example', '+20230000001'),
  ('7ec4cc90-5a4f-47ed-af36-8b1f863f9502', 'Shield Health', 'support@shield.example', '+20230000002')
on conflict (id) do update
set
  name = excluded.name,
  contact_email = excluded.contact_email,
  phone = excluded.phone;

insert into public.corporates (id, company_name, contact_email)
values
  ('43089a90-cfa2-4d31-a5c6-806db877b901', 'NeoMed Corporate', 'hr@neomed.example')
on conflict (id) do update
set
  company_name = excluded.company_name,
  contact_email = excluded.contact_email;

with users_map as (
  select
    max(id) filter (where email = 'seed.patient1@medlink.app') as patient1_id,
    max(id) filter (where email = 'seed.patient2@medlink.app') as patient2_id,
    max(id) filter (where email = 'seed.doctor1@medlink.app') as doctor1_id,
    max(id) filter (where email = 'seed.doctor2@medlink.app') as doctor2_id,
    max(id) filter (where email = 'seed.hospital.admin@medlink.app') as hospital_admin_id
  from auth.users
),
specs as (
  select
    (select id from public.specializations where name = 'Cardiology' limit 1) as card_id,
    (select id from public.specializations where name = 'Pediatrics' limit 1) as ped_id
)
insert into public.doctors (id, moh_license_number, specialization_id, moh_license_url, verified)
select doctor1_id, 'MOH-DR-0001', card_id, 'https://example.com/licenses/doctor1.jpg', true
from users_map, specs
union all
select doctor2_id, 'MOH-DR-0002', ped_id, 'https://example.com/licenses/doctor2.jpg', false
from users_map, specs
on conflict (id) do update
set
  moh_license_number = excluded.moh_license_number,
  specialization_id = excluded.specialization_id,
  moh_license_url = excluded.moh_license_url,
  verified = excluded.verified;

with users_map as (
  select
    max(id) filter (where email = 'seed.patient1@medlink.app') as patient1_id,
    max(id) filter (where email = 'seed.patient2@medlink.app') as patient2_id,
    max(id) filter (where email = 'seed.doctor1@medlink.app') as doctor1_id,
    max(id) filter (where email = 'seed.doctor2@medlink.app') as doctor2_id,
    max(id) filter (where email = 'seed.hospital.admin@medlink.app') as hospital_admin_id
  from auth.users
)
insert into public.hospital_admins (id, hospital_id)
select hospital_admin_id, 'f2165e47-a9a9-4db0-9f66-d0df4d95d501' from users_map
on conflict (id) do update
set hospital_id = excluded.hospital_id;

with users_map as (
  select
    max(id) filter (where email = 'seed.doctor1@medlink.app') as doctor1_id,
    max(id) filter (where email = 'seed.doctor2@medlink.app') as doctor2_id
  from auth.users
)
insert into public.hospital_doctors (id, hospital_id, doctor_id, joined_at)
select 'ef22f3a0-cfc7-4f93-af49-c6484f526901', 'f2165e47-a9a9-4db0-9f66-d0df4d95d501', doctor1_id, timezone('utc', now()) from users_map
union all
select '2ed0c62d-5b3a-4575-a52c-6685ac8cd902', '5914535a-f95a-4ca1-bf74-e3d6a7ac0102', doctor2_id, timezone('utc', now()) from users_map
on conflict (id) do update
set
  hospital_id = excluded.hospital_id,
  doctor_id = excluded.doctor_id,
  joined_at = excluded.joined_at;

with users_map as (
  select
    max(id) filter (where email = 'seed.patient1@medlink.app') as patient1_id,
    max(id) filter (where email = 'seed.patient2@medlink.app') as patient2_id,
    max(id) filter (where email = 'seed.doctor1@medlink.app') as doctor1_id,
    max(id) filter (where email = 'seed.doctor2@medlink.app') as doctor2_id
  from auth.users
)
insert into public.patient_insurance (id, patient_id, insurance_company_id, policy_number, coverage_details, active)
select 'fb754025-cf57-4f5f-97ac-cf0616e48101', patient1_id, '25e9f225-4a9a-4210-bb39-a02e19ed1e01', 'AMAN-PL-1001', 'Outpatient and emergency coverage', true from users_map
union all
select '6a7fa633-ce5a-4989-b8bb-bead4f008102', patient2_id, '7ec4cc90-5a4f-47ed-af36-8b1f863f9502', 'SHIELD-PL-2001', 'Inpatient and surgery coverage', true from users_map
on conflict (id) do update
set
  patient_id = excluded.patient_id,
  insurance_company_id = excluded.insurance_company_id,
  policy_number = excluded.policy_number,
  coverage_details = excluded.coverage_details,
  active = excluded.active;

with users_map as (
  select
    max(id) filter (where email = 'seed.patient1@medlink.app') as patient1_id,
    max(id) filter (where email = 'seed.patient2@medlink.app') as patient2_id
  from auth.users
)
insert into public.corporate_employees (id, corporate_id, patient_id, employee_code)
select '7af8cb3b-45b2-4f03-b827-cf7ba973ec01', '43089a90-cfa2-4d31-a5c6-806db877b901', patient1_id, 'NEO-EMP-001' from users_map
union all
select '6d29ea53-91b4-45f6-9fc9-ed6f82a2bb02', '43089a90-cfa2-4d31-a5c6-806db877b901', patient2_id, 'NEO-EMP-002' from users_map
on conflict (id) do update
set
  corporate_id = excluded.corporate_id,
  patient_id = excluded.patient_id,
  employee_code = excluded.employee_code;

with users_map as (
  select
    max(id) filter (where email = 'seed.patient1@medlink.app') as patient1_id,
    max(id) filter (where email = 'seed.patient2@medlink.app') as patient2_id,
    max(id) filter (where email = 'seed.doctor1@medlink.app') as doctor1_id,
    max(id) filter (where email = 'seed.doctor2@medlink.app') as doctor2_id
  from auth.users
)
insert into public.appointments (id, patient_id, doctor_id, hospital_id, appointment_date, status, notes)
select 'e0cfbc6f-88cb-4ef8-aeba-b0c972132101', patient1_id, doctor1_id, 'f2165e47-a9a9-4db0-9f66-d0df4d95d501', '2026-03-20T10:00:00Z', 'scheduled', 'Routine checkup' from users_map
union all
select '0a1eb25f-5f7e-4de2-a267-5e7612bcf402', patient2_id, doctor2_id, '5914535a-f95a-4ca1-bf74-e3d6a7ac0102', '2026-03-22T11:30:00Z', 'completed', 'Follow-up visit' from users_map
on conflict (id) do update
set
  patient_id = excluded.patient_id,
  doctor_id = excluded.doctor_id,
  hospital_id = excluded.hospital_id,
  appointment_date = excluded.appointment_date,
  status = excluded.status,
  notes = excluded.notes;

with users_map as (
  select
    max(id) filter (where email = 'seed.patient1@medlink.app') as patient1_id,
    max(id) filter (where email = 'seed.patient2@medlink.app') as patient2_id,
    max(id) filter (where email = 'seed.doctor1@medlink.app') as doctor1_id,
    max(id) filter (where email = 'seed.doctor2@medlink.app') as doctor2_id
  from auth.users
)
insert into public.medical_records (id, patient_id, doctor_id, diagnosis, notes)
select 'beaf7454-bd43-4fcb-a790-5cb4a8cab101', patient1_id, doctor1_id, 'Hypertension Stage 1', 'Lifestyle changes advised' from users_map
union all
select 'fa0b3784-22e3-4013-b5b9-c7294abb6d02', patient2_id, doctor2_id, 'Seasonal Allergy', 'Antihistamine prescribed' from users_map
on conflict (id) do update
set
  patient_id = excluded.patient_id,
  doctor_id = excluded.doctor_id,
  diagnosis = excluded.diagnosis,
  notes = excluded.notes;

with users_map as (
  select
    max(id) filter (where email = 'seed.patient1@medlink.app') as patient1_id,
    max(id) filter (where email = 'seed.patient2@medlink.app') as patient2_id,
    max(id) filter (where email = 'seed.doctor1@medlink.app') as doctor1_id,
    max(id) filter (where email = 'seed.doctor2@medlink.app') as doctor2_id
  from auth.users
)
insert into public.allergies (id, patient_id, allergen_name, reaction, severity)
select '9f42888d-5f6d-4db7-860f-fd9f49000101', patient1_id, 'Penicillin', 'Rash', 'moderate' from users_map
union all
select '5f7c4ff0-cf54-4e76-9e29-86762ab8ad02', patient2_id, 'Pollen', 'Sneezing', 'mild' from users_map
on conflict (id) do update
set
  patient_id = excluded.patient_id,
  allergen_name = excluded.allergen_name,
  reaction = excluded.reaction,
  severity = excluded.severity;

with users_map as (
  select
    max(id) filter (where email = 'seed.patient1@medlink.app') as patient1_id,
    max(id) filter (where email = 'seed.patient2@medlink.app') as patient2_id
  from auth.users
)
insert into public.chronic_conditions (id, patient_id, condition_name, notes, diagnosed_at)
select 'ba774a3e-3de8-485e-a4ad-89f6e4d8c801', patient1_id, 'Hypertension', 'Monitor blood pressure weekly', '2024-05-12' from users_map
union all
select 'd44bc0ff-dd98-4577-95ed-53026ef34a02', patient2_id, 'Asthma', 'Carry inhaler', '2020-09-01' from users_map
on conflict (id) do update
set
  patient_id = excluded.patient_id,
  condition_name = excluded.condition_name,
  notes = excluded.notes,
  diagnosed_at = excluded.diagnosed_at;

with users_map as (
  select
    max(id) filter (where email = 'seed.patient1@medlink.app') as patient1_id,
    max(id) filter (where email = 'seed.patient2@medlink.app') as patient2_id,
    max(id) filter (where email = 'seed.doctor1@medlink.app') as doctor1_id,
    max(id) filter (where email = 'seed.doctor2@medlink.app') as doctor2_id
  from auth.users
)
insert into public.lab_tests (id, patient_id, doctor_id, test_name, result_value, normal_range, unit, file_url, storage_bucket, storage_path, test_date)
select 'f2adf238-0ce0-4f48-9105-087fcd9f7401', patient1_id, doctor1_id, 'CBC', 'Normal', '4.5-11', 'x10^3/uL', 'https://example.com/lab/cbc-001.pdf', 'lab-tests-attachments', 'seed/cbc-001.pdf', '2026-03-01' from users_map
union all
select '74a5b6b8-540a-4d87-ad99-3de43f7eaf02', patient2_id, doctor2_id, 'IgE', 'High', '0-100', 'IU/mL', 'https://example.com/lab/ige-001.pdf', 'lab-tests-attachments', 'seed/ige-001.pdf', '2026-03-02' from users_map
on conflict (id) do update
set
  patient_id = excluded.patient_id,
  doctor_id = excluded.doctor_id,
  test_name = excluded.test_name,
  result_value = excluded.result_value,
  normal_range = excluded.normal_range,
  unit = excluded.unit,
  file_url = excluded.file_url,
  storage_bucket = excluded.storage_bucket,
  storage_path = excluded.storage_path,
  test_date = excluded.test_date;

with users_map as (
  select
    max(id) filter (where email = 'seed.patient1@medlink.app') as patient1_id,
    max(id) filter (where email = 'seed.patient2@medlink.app') as patient2_id,
    max(id) filter (where email = 'seed.doctor1@medlink.app') as doctor1_id,
    max(id) filter (where email = 'seed.doctor2@medlink.app') as doctor2_id
  from auth.users
)
insert into public.scans (id, patient_id, doctor_id, scan_type, file_url, storage_bucket, storage_path, notes, scan_date)
select '0c66be64-e75a-4718-b046-f9ef077a0f01', patient1_id, doctor1_id, 'Xray', 'https://example.com/scan/xray-001.jpg', 'scan-attachments', 'seed/xray-001.jpg', 'Chest is clear', '2026-03-04' from users_map
union all
select '4662ced7-f2f2-42f8-a7dc-c3f787744502', patient2_id, doctor2_id, 'CT', 'https://example.com/scan/ct-001.jpg', 'scan-attachments', 'seed/ct-001.jpg', 'No acute findings', '2026-03-05' from users_map
on conflict (id) do update
set
  patient_id = excluded.patient_id,
  doctor_id = excluded.doctor_id,
  scan_type = excluded.scan_type,
  file_url = excluded.file_url,
  storage_bucket = excluded.storage_bucket,
  storage_path = excluded.storage_path,
  notes = excluded.notes,
  scan_date = excluded.scan_date;

with users_map as (
  select
    max(id) filter (where email = 'seed.patient1@medlink.app') as patient1_id,
    max(id) filter (where email = 'seed.patient2@medlink.app') as patient2_id,
    max(id) filter (where email = 'seed.doctor1@medlink.app') as doctor1_id,
    max(id) filter (where email = 'seed.doctor2@medlink.app') as doctor2_id
  from auth.users
)
insert into public.prescriptions (id, patient_id, doctor_id, medication_name, dosage, duration, instructions)
select 'e16ce410-63bc-41c6-b4b1-6c96d3ef5a01', patient1_id, doctor1_id, 'Amlodipine', '5mg once daily', '30 days', 'Take after breakfast' from users_map
union all
select '7c189fd6-8ca5-4f0b-bdb8-f815209f3b02', patient2_id, doctor2_id, 'Cetirizine', '10mg at night', '14 days', 'Avoid driving if drowsy' from users_map
on conflict (id) do update
set
  patient_id = excluded.patient_id,
  doctor_id = excluded.doctor_id,
  medication_name = excluded.medication_name,
  dosage = excluded.dosage,
  duration = excluded.duration,
  instructions = excluded.instructions;

with users_map as (
  select
    max(id) filter (where email = 'seed.patient1@medlink.app') as patient1_id,
    max(id) filter (where email = 'seed.patient2@medlink.app') as patient2_id,
    max(id) filter (where email = 'seed.doctor1@medlink.app') as doctor1_id,
    max(id) filter (where email = 'seed.doctor2@medlink.app') as doctor2_id
  from auth.users
)
insert into public.conversations (id, patient_id, doctor_id)
select '23205bfb-8cb2-4fea-ab9e-d9d33665f911', patient1_id, doctor1_id from users_map
union all
select 'ce7f4f16-5f70-4041-a4dd-c5d86d3a8f12', patient2_id, doctor2_id from users_map
on conflict (id) do update
set
  patient_id = excluded.patient_id,
  doctor_id = excluded.doctor_id;

with users_map as (
  select
    max(id) filter (where email = 'seed.patient1@medlink.app') as patient1_id,
    max(id) filter (where email = 'seed.doctor1@medlink.app') as doctor1_id,
    max(id) filter (where email = 'seed.doctor2@medlink.app') as doctor2_id
  from auth.users
)
insert into public.messages (id, conversation_id, sender_id, message_text, is_read)
select 'cb84ffdf-80c1-4bb2-849f-0d070f278601', '23205bfb-8cb2-4fea-ab9e-d9d33665f911', patient1_id, 'Doctor, I uploaded my latest blood pressure readings.', true from users_map
union all
select '514ca590-98cb-4aa5-b0b3-f8ca60f36b02', '23205bfb-8cb2-4fea-ab9e-d9d33665f911', doctor1_id, 'Great, continue medication and monitor for one week.', false from users_map
union all
select '7d232e7d-39cd-44cc-bc27-bfd5e2929303', 'ce7f4f16-5f70-4041-a4dd-c5d86d3a8f12', doctor2_id, 'Your allergy panel is ready.', false from users_map
on conflict (id) do update
set
  conversation_id = excluded.conversation_id,
  sender_id = excluded.sender_id,
  message_text = excluded.message_text,
  is_read = excluded.is_read;
