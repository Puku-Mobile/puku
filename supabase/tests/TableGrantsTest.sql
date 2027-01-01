begin;

create extension if not exists pgtap with schema extensions;

select plan(9);

select is(
  (
    select count(*)::int
    from information_schema.role_table_grants
    where grantee = 'anon'
      and table_schema = 'public'
      and table_name in ('profiles', 'pets', 'chore_schedules', 'chores', 'posts')
  ),
  0,
  'anon holds no privileges on the app tables'
);

select is(
  (
    select count(*)::int
    from information_schema.role_table_grants
    where grantee = 'authenticated'
      and table_schema = 'public'
      and table_name in ('profiles', 'pets', 'chore_schedules', 'chores', 'posts')
      and privilege_type in ('TRUNCATE', 'TRIGGER', 'REFERENCES')
  ),
  0,
  'authenticated cannot truncate, add triggers to or reference the app tables'
);

create table public.grants_probe (id int);

select ok(
  not has_table_privilege('anon', 'public.grants_probe', 'select'),
  'tables created later are not readable by anon'
);

select ok(
  not has_table_privilege('authenticated', 'public.grants_probe', 'truncate'),
  'tables created later cannot be truncated by authenticated'
);

select ok(
  not has_table_privilege('authenticated', 'public.pets', 'maintain'),
  'authenticated cannot vacuum, reindex or lock the app tables'
);

create function public.grants_probe_function() returns int language sql as $$ select 1 $$;

select ok(
  not has_function_privilege('anon', 'public.grants_probe_function()', 'execute'),
  'functions created later cannot be called by anon'
);

select ok(
  not has_function_privilege('authenticated', 'public.grants_probe_function()', 'execute'),
  'functions created later cannot be called by signed-in users'
);

insert into public.pets (name, pet_type) values ('Puffy', 'dog');

set local role anon;

select throws_ok(
  $$ select count(*) from public.pets $$,
  '42501',
  null,
  'anon cannot query pets'
);

reset role;

set local role authenticated;

select throws_ok(
  $$ select count(*) from public.pets $$,
  '42501',
  null,
  'signed-in users cannot query pets directly'
);

reset role;

select * from finish();

rollback;
