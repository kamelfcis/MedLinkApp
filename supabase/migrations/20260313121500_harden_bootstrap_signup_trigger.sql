-- Harden auth signup bootstrap trigger to avoid generic
-- "Database error saving new user" failures from unique/FK conflicts.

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
  raw_phone text;
  safe_phone text;
  generated_national_id text;
  generated_license_number text;
begin
  role_text := coalesce(new.raw_user_meta_data ->> 'role', 'patient');

  resolved_role := case
    when role_text = 'doctor' then 'doctor'::public.user_role
    else 'patient'::public.user_role
  end;

  raw_phone := nullif(trim(coalesce(new.raw_user_meta_data ->> 'phone_number', '')), '');
  safe_phone := raw_phone;
  if safe_phone is not null
     and exists (
       select 1
       from public.profiles p
       where p.phone_number = safe_phone
         and p.id <> new.id
     ) then
    safe_phone := null;
  end if;

  insert into public.profiles (id, full_name, phone_number, role)
  values (
    new.id,
    coalesce(nullif(new.raw_user_meta_data ->> 'full_name', ''), 'MedLink User'),
    safe_phone,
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

    if exists (
      select 1
      from public.patients p
      where p.national_id = generated_national_id
        and p.id <> new.id
    ) then
      generated_national_id := 'TEMP-NID-' || substr(replace(new.id::text, '-', ''), 1, 12);
    end if;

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
      if not exists (select 1 from public.specializations s where s.id = specialization_uuid) then
        specialization_uuid := null;
      end if;
    end if;

    generated_license_number := coalesce(
      nullif(new.raw_user_meta_data ->> 'moh_license_number', ''),
      'TEMP-LIC-' || substr(replace(new.id::text, '-', ''), 1, 12)
    );
    if exists (
      select 1
      from public.doctors d
      where d.moh_license_number = generated_license_number
        and d.id <> new.id
    ) then
      generated_license_number := 'TEMP-LIC-' || substr(replace(new.id::text, '-', ''), 1, 12);
    end if;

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
