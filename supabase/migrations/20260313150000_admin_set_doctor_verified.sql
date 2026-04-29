-- Super admin can set doctor verification status from admin dashboard.

set check_function_bodies = off;

create or replace function public.admin_set_doctor_verified(
  p_doctor_id uuid,
  p_verified boolean
)
returns void
language plpgsql
security definer
set search_path = public
as $$
begin
  if not public.is_super_admin(auth.uid()) then
    raise exception 'Only super_admin can update doctor verification.';
  end if;

  update public.doctors d
  set verified = coalesce(p_verified, d.verified)
  where d.id = p_doctor_id;

  if not found then
    raise exception 'Doctor not found.';
  end if;
end;
$$;

grant execute on function public.admin_set_doctor_verified(uuid, boolean) to authenticated;
