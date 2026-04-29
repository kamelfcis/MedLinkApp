-- Add phone number to profiles (profiles-only storage model)
alter table public.profiles
  add column if not exists phone_number text;

-- Keep phone unique when provided, while allowing nulls for existing users.
create unique index if not exists idx_profiles_phone_number_unique_not_null
  on public.profiles(phone_number)
  where phone_number is not null;
