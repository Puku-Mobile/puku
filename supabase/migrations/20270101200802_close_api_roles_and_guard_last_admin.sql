create schema if not exists private;

revoke all on schema private from public, anon, authenticated;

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

create function private.lock_admin_roles()
returns void
language sql
set search_path = ''
as $$
  select pg_advisory_xact_lock(hashtext('puku.admin_roles'));
$$;

create function private.other_admin_exists(excluded_id uuid)
returns boolean
language sql
stable
set search_path = ''
as $$
  select exists (
    select 1
    from public.profiles
    where user_type = 'admin'
      and id <> excluded_id
  );
$$;

create function private.keep_one_admin()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if old.user_type = 'admin' and (tg_op = 'DELETE' or new.user_type <> 'admin') then
    perform private.lock_admin_roles();

    if not private.other_admin_exists(old.id) then
      raise exception 'There must always be at least one admin' using errcode = 'PT409';
    end if;
  end if;

  if tg_op = 'DELETE' then
    return old;
  end if;

  return new;
end;
$$;

create trigger profiles_keep_one_admin
  before update of user_type or delete on public.profiles
  for each row execute function private.keep_one_admin();

revoke execute on all functions in schema private from public, anon, authenticated;
