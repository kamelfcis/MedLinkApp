-- Ensure Supabase realtime channel works for chat tables.
-- Adds tables to supabase_realtime publication and sets replica identity.

alter table if exists public.messages replica identity full;
alter table if exists public.conversations replica identity full;
alter table if exists public.appointments replica identity full;

do $$
begin
  begin
    alter publication supabase_realtime add table public.messages;
  exception
    when duplicate_object then null;
    when undefined_object then null;
  end;

  begin
    alter publication supabase_realtime add table public.conversations;
  exception
    when duplicate_object then null;
    when undefined_object then null;
  end;

  begin
    alter publication supabase_realtime add table public.appointments;
  exception
    when duplicate_object then null;
    when undefined_object then null;
  end;
end
$$;
