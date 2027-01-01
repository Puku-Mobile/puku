begin;

create extension if not exists pgtap with schema extensions;

select plan(9);

create function pg_temp.api_role_table_access_count()
returns int
language sql
as $$
  select count(*)::int
  from pg_class c
  join pg_namespace n on n.oid = c.relnamespace
  cross join (values ('anon'), ('authenticated')) as api(role_name)
  where n.nspname = 'public'
    and c.relkind in ('r', 'v', 'm', 'p', 'f')
    and (
      has_table_privilege(api.role_name, c.oid, 'select, insert, update, delete, truncate, references, trigger')
      or has_any_column_privilege(api.role_name, c.oid, 'select, insert, update, references')
    );
$$;

create function pg_temp.api_role_sequence_access_count()
returns int
language sql
as $$
  select count(*)::int
  from pg_class c
  join pg_namespace n on n.oid = c.relnamespace
  cross join (values ('anon'), ('authenticated')) as api(role_name)
  where n.nspname = 'public'
    and c.relkind = 'S'
    and has_sequence_privilege(api.role_name, c.oid, 'usage, select, update');
$$;

create function pg_temp.api_role_function_access_count(schema_name text)
returns int
language sql
as $$
  select count(*)::int
  from pg_proc p
  join pg_namespace n on n.oid = p.pronamespace
  cross join (values ('anon'), ('authenticated')) as api(role_name)
  where n.nspname = schema_name
    and has_function_privilege(api.role_name, p.oid, 'execute');
$$;

select is(pg_temp.api_role_table_access_count(), 0, 'anon and authenticated, directly or through PUBLIC, can use no public table or column');

select is(pg_temp.api_role_function_access_count('public'), 0, 'anon and authenticated cannot call any public function');

select is(pg_temp.api_role_function_access_count('private'), 0, 'anon and authenticated cannot call any private helper');

create table public.later_probe (id int);

create sequence public.later_probe_seq;

create function public.later_probe_function() returns int language sql as $$ select 1 $$;

select is(pg_temp.api_role_table_access_count(), 0, 'tables created later are closed to anon and authenticated');

select is(pg_temp.api_role_sequence_access_count(), 0, 'sequences created later are closed to anon and authenticated');

select is(pg_temp.api_role_function_access_count('public'), 0, 'functions created later are closed to anon and authenticated');

set local role authenticated;

select throws_ok(
  $$ update public.profiles set first_name = 'X' $$,
  '42501',
  null,
  'signed-in users cannot update profiles directly'
);

reset role;

select ok(
  has_table_privilege('service_role', 'public.profiles', 'update')
    and has_table_privilege('service_role', 'public.pets', 'insert'),
  'the server role keeps access to the app tables'
);

select is(
  (
    select count(*)::int
    from pg_class c
    join pg_namespace n on n.oid = c.relnamespace
    where n.nspname = 'public'
      and c.relname in ('profiles', 'pets', 'chore_schedules', 'chores', 'posts')
      and has_table_privilege('service_role', c.oid, 'truncate, trigger, references, maintain')
  ),
  0,
  'the server role cannot truncate, add triggers to, reference or maintain the app tables'
);

select * from finish();

rollback;
