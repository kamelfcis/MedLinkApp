-- Create profile/domain rows automatically when auth.users is created.
-- This avoids client-side RLS insert failures during signup flows that do not
-- immediately return an authenticated session.

create or replace function public.bootstrap_new_user_profile()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  role_text text;
  resolved_role public.user_role;
  specialization_text text;
  specialization_uuid uuid;
  generated_national_id text;
  generated_license_number text;
begin
  role_text := coalesce(new.raw_user_meta_data ->> 'role', 'patient');

  resolved_role := case
    when role_text = 'doctor' then 'doctor'::public.user_role
    else 'patient'::public.user_role
  end;

  insert into public.profiles (id, full_name, phone_number, role)
  values (
    new.id,
    coalesce(nullif(new.raw_user_meta_data ->> 'full_name', ''), 'MedLink User'),
    nullif(new.raw_user_meta_data ->> 'phone_number', ''),
    resolved_role
  )
  on conflict (id) do update
  set
    full_name = excluded.full_name,
    phone_number = excluded.phone_number,
    role = excluded.role;

  if resolved_role = 'patient'::public.user_role then
    generated_national_id := coalesce(
      nullif(new.raw_user_meta_data ->> 'national_id', ''),
      'TEMP-NID-' || substr(replace(new.id::text, '-', ''), 1, 12)
    );

    insert into public.patients (id, national_id, qr_code)
    values (
      new.id,
      generated_national_id,
      'ML-' || upper(substr(replace(new.id::text, '-', ''), 1, 8))
    )
    on conflict (id) do update
    set
      national_id = excluded.national_id,
      qr_code = excluded.qr_code;
  elsif resolved_role = 'doctor'::public.user_role then
    specialization_text := nullif(new.raw_user_meta_data ->> 'specialization_id', '');
    specialization_uuid := null;
    if specialization_text is not null
       and specialization_text ~* '^[0-9a-f]{8}-[0-9a-f]{4}-[1-5][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$' then
      specialization_uuid := specialization_text::uuid;
    end if;

    generated_license_number := coalesce(
      nullif(new.raw_user_meta_data ->> 'moh_license_number', ''),
      'TEMP-LIC-' || substr(replace(new.id::text, '-', ''), 1, 12)
    );

    insert into public.doctors (id, moh_license_number, specialization_id, moh_license_url)
    values (
      new.id,
      generated_license_number,
      specialization_uuid,
      nullif(new.raw_user_meta_data ->> 'moh_license_url', '')
    )
    on conflict (id) do update
    set
      moh_license_number = excluded.moh_license_number,
      specialization_id = coalesce(excluded.specialization_id, doctors.specialization_id),
      moh_license_url = coalesce(excluded.moh_license_url, doctors.moh_license_url);
  end if;

  return new;
end;
$$;

drop trigger if exists on_auth_user_created_bootstrap_profile on auth.users;

create trigger on_auth_user_created_bootstrap_profile
after insert on auth.users
for each row
execute function public.bootstrap_new_user_profile();
