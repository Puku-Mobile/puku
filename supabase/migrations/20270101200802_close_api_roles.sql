revoke all on all tables in schema public from anon, authenticated;

revoke all on all sequences in schema public from anon, authenticated;

revoke execute on all functions in schema public from anon, authenticated;

alter default privileges for role postgres in schema public revoke all on tables from authenticated;

alter default privileges for role postgres in schema public revoke all on sequences from authenticated;

alter default privileges for role postgres in schema public revoke execute on functions from authenticated;

revoke truncate, trigger, references, maintain
  on public.profiles, public.pets, public.chore_schedules, public.chores, public.posts
  from service_role;

alter table public.profiles
  add constraint profiles_avatar_path_is_own_file
  check (avatar_path is null or avatar_path = id::text || '.jpg');
