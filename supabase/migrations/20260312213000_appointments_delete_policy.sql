-- Allow hard delete of appointments by owner patient (and super admin).
drop policy if exists appointments_delete_policy on public.appointments;
create policy appointments_delete_policy
on public.appointments
for delete
using (
  auth.uid() = patient_id
  or public.is_super_admin(auth.uid())
);
