create schema if not exists private;

revoke all on schema private from public, anon, authenticated;

revoke insert, update, delete on public.profiles from authenticated;

grant update (first_name, last_name, avatar_path) on public.profiles to authenticated;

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

revoke execute on all functions in schema private from public, anon, authenticated;

create function public.is_admin()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.profiles
    where id = auth.uid()
      and user_type = 'admin'
  );
$$;

revoke execute on function public.is_admin() from public, anon;

grant execute on function public.is_admin() to authenticated;

create function public.set_user_role(target uuid, new_role public.user_type)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  if new_role is null then
    raise exception 'A role is required' using errcode = '22004';
  end if;

  if not public.is_admin() then
    raise exception 'Only admins can change roles' using errcode = '42501';
  end if;

  perform private.lock_admin_roles();

  if not public.is_admin() then
    raise exception 'Only admins can change roles' using errcode = '42501';
  end if;

  update public.profiles
  set user_type = new_role
  where id = target;

  if not found then
    raise exception 'User not found' using errcode = 'PT404';
  end if;
end;
$$;

revoke execute on function public.set_user_role(uuid, public.user_type) from public, anon;

grant execute on function public.set_user_role(uuid, public.user_type) to authenticated;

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

create function private.lock_admin_roles_before_account_delete()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  perform private.lock_admin_roles();
  return old;
end;
$$;

revoke execute on all functions in schema private from public, anon, authenticated;

create trigger on_auth_user_deleting
  before delete on auth.users
  for each row execute function private.lock_admin_roles_before_account_delete();
