alter table public.profiles
  add constraint profiles_first_name_length check (char_length(first_name) <= 100),
  add constraint profiles_last_name_length check (char_length(last_name) <= 100);

create function public.name_from_sign_up_metadata(metadata jsonb, field text)
returns text
language sql
immutable
set search_path = ''
as $$
  select case
    when jsonb_typeof(metadata -> field) = 'string'
      then regexp_replace(metadata ->> field, '^[\s\u00a0\u180e\u200b-\u200d\u2060\u3164\ufeff]+|[\s\u00a0\u180e\u200b-\u200d\u2060\u3164\ufeff]+$', '', 'g')
    else ''
  end;
$$;

revoke execute on function public.name_from_sign_up_metadata(jsonb, text) from public, anon, authenticated;

create function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.profiles (id, first_name, last_name)
  values (
    new.id,
    public.name_from_sign_up_metadata(new.raw_user_meta_data, 'first_name'),
    public.name_from_sign_up_metadata(new.raw_user_meta_data, 'last_name')
  );
  return new;
end;
$$;

revoke execute on function public.handle_new_user() from public, anon, authenticated;

create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();
