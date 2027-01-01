begin;

create extension if not exists pgtap with schema extensions;

select plan(19);

insert into auth.users (id, email, raw_user_meta_data)
values (
  '11111111-1111-1111-1111-111111111111',
  'first@example.com',
  '{"first_name": "Ada", "last_name": "Lovelace"}'
);

select is(
  (select count(*)::int from public.profiles where id = '11111111-1111-1111-1111-111111111111'),
  1,
  'signing up creates exactly one profile'
);

select is(
  (select first_name || ' ' || last_name from public.profiles where id = '11111111-1111-1111-1111-111111111111'),
  'Ada Lovelace',
  'the profile takes its names from the sign-up metadata'
);

select is(
  (select user_type::text from public.profiles where id = '11111111-1111-1111-1111-111111111111'),
  'user',
  'a new profile is a regular user'
);

insert into auth.users (id, email, raw_user_meta_data)
values (
  '22222222-2222-2222-2222-222222222222',
  'sneaky@example.com',
  '{"first_name": "Sneaky", "last_name": "Person", "user_type": "admin"}'
);

select is(
  (select user_type::text from public.profiles where id = '22222222-2222-2222-2222-222222222222'),
  'user',
  'sign-up metadata cannot make a user an admin'
);

insert into auth.users (id, email, raw_user_meta_data)
values (
  '33333333-3333-3333-3333-333333333333',
  'spaces@example.com',
  '{"first_name": "  Grace  ", "last_name": " Hopper "}'
);

select is(
  (select first_name || '|' || last_name from public.profiles where id = '33333333-3333-3333-3333-333333333333'),
  'Grace|Hopper',
  'names are trimmed'
);

select throws_ok(
  $$insert into auth.users (id, email, raw_user_meta_data)
    values ('44444444-4444-4444-4444-444444444444', 'nonames@example.com', '{}')$$,
  '23514',
  null,
  'sign-up without names is rejected'
);

select throws_ok(
  $$insert into auth.users (id, email, raw_user_meta_data)
    values ('55555555-5555-5555-5555-555555555555', 'blank@example.com', '{"first_name": "   ", "last_name": "Blank"}')$$,
  '23514',
  null,
  'sign-up with a blank name is rejected'
);

select is(
  (select count(*)::int from auth.users where id in ('44444444-4444-4444-4444-444444444444', '55555555-5555-5555-5555-555555555555')),
  0,
  'a rejected sign-up leaves no auth user behind'
);

insert into auth.users (id, email, raw_user_meta_data)
values (
  '77777777-7777-7777-7777-777777777777',
  'tabs@example.com',
  jsonb_build_object('first_name', E'\tKatherine\n', 'last_name', E'Johnson\u00a0\r')
);

select is(
  (select first_name || '|' || last_name from public.profiles where id = '77777777-7777-7777-7777-777777777777'),
  'Katherine|Johnson',
  'tabs, newlines and non-breaking spaces are trimmed'
);

select throws_ok(
  $$insert into auth.users (id, email, raw_user_meta_data)
    values ('88888888-8888-8888-8888-888888888888', 'object@example.com', '{"first_name": {"a": 1}, "last_name": "Obj"}')$$,
  '23514',
  null,
  'a non-string first name is rejected'
);

select throws_ok(
  $$insert into auth.users (id, email, raw_user_meta_data)
    values ('99999999-9999-9999-9999-999999999999', 'array@example.com', '{"first_name": "Arr", "last_name": ["x"]}')$$,
  '23514',
  null,
  'a non-string last name is rejected'
);

select throws_ok(
  format(
    $$insert into auth.users (id, email, raw_user_meta_data)
      values ('aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'long@example.com', %L)$$,
    jsonb_build_object('first_name', repeat('a', 101), 'last_name', 'Long')
  ),
  '23514',
  null,
  'a first name over 100 characters is rejected'
);

insert into auth.users (id, email, raw_user_meta_data)
values (
  'bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb',
  'max@example.com',
  jsonb_build_object('first_name', repeat('a', 100), 'last_name', 'Max', 'avatar_path', 'someone-else.jpg')
);

select is(
  (select char_length(first_name) from public.profiles where id = 'bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb'),
  100,
  'a first name of exactly 100 characters is accepted'
);

select is(
  (select avatar_path from public.profiles where id = 'bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb'),
  null,
  'sign-up metadata cannot set the avatar path'
);

insert into auth.users (id, email, raw_user_meta_data)
values (
  'cccccccc-cccc-cccc-cccc-cccccccccccc',
  'joiners@example.com',
  jsonb_build_object('first_name', E'\u200dMary\u2060', 'last_name', E'\u3164Jackson\u200c')
);

select is(
  (select first_name || '|' || last_name from public.profiles where id = 'cccccccc-cccc-cccc-cccc-cccccccccccc'),
  'Mary|Jackson',
  'invisible joiners and fillers are trimmed'
);

select throws_ok(
  format(
    $$insert into auth.users (id, email, raw_user_meta_data)
      values ('dddddddd-dddd-dddd-dddd-dddddddddddd', 'invisible@example.com', %L)$$,
    jsonb_build_object('first_name', E'\u200d\u180e', 'last_name', 'Invisible')
  ),
  '23514',
  null,
  'a name made only of invisible characters is rejected'
);

select ok(
  (select prosecdef from pg_proc where oid = 'public.handle_new_user()'::regprocedure),
  'handle_new_user runs as security definer'
);

select ok(
  (select 'search_path=""' = any (proconfig) from pg_proc where oid = 'public.handle_new_user()'::regprocedure),
  'handle_new_user has an empty fixed search_path'
);

select ok(
  not has_function_privilege('authenticated', 'public.handle_new_user()', 'execute')
    and not has_function_privilege('anon', 'public.handle_new_user()', 'execute'),
  'API roles cannot call handle_new_user directly'
);

select * from finish();

rollback;
