begin;

create extension if not exists pgtap with schema extensions;

select plan(15);

insert into auth.users (id, email, raw_user_meta_data)
values
  ('a0000000-0000-0000-0000-000000000001', 'admin@example.com', '{"first_name": "Ann", "last_name": "Admin"}'),
  ('b0000000-0000-0000-0000-000000000002', 'user@example.com', '{"first_name": "Uma", "last_name": "User"}'),
  ('c0000000-0000-0000-0000-000000000003', 'other@example.com', '{"first_name": "Otto", "last_name": "Other"}');

update public.profiles set user_type = 'admin' where id = 'a0000000-0000-0000-0000-000000000001';

select has_trigger('public', 'profiles', 'profiles_keep_one_admin', 'the last-admin guard trigger is on profiles');

select ok(
  not has_schema_privilege('authenticated', 'private', 'usage')
    and not has_schema_privilege('anon', 'private', 'usage'),
  'API roles cannot reach the private helper schema'
);

set local role service_role;

select throws_ok(
  $$update public.profiles set user_type = 'user' where id = 'a0000000-0000-0000-0000-000000000001'$$,
  'PT409',
  null,
  'the last admin cannot be demoted'
);

select lives_ok(
  $$update public.profiles set user_type = 'admin' where id = 'b0000000-0000-0000-0000-000000000002'$$,
  'a user can be promoted'
);

select lives_ok(
  $$update public.profiles set user_type = 'user' where id = 'a0000000-0000-0000-0000-000000000001'$$,
  'an admin can be demoted while another admin remains'
);

select lives_ok(
  $$update public.profiles set user_type = 'admin' where id = 'b0000000-0000-0000-0000-000000000002'$$,
  'setting an admin to admin again is allowed'
);

reset role;

update public.profiles set user_type = 'admin' where id = 'a0000000-0000-0000-0000-000000000001';

select is(
  (select count(*)::int from public.profiles where user_type = 'admin'),
  2,
  'two admins exist before the bulk demotion'
);

set local role service_role;

select throws_ok(
  $$update public.profiles set user_type = 'user' where user_type = 'admin'$$,
  'PT409',
  null,
  'demoting every admin in one statement is blocked'
);

reset role;

update public.profiles set user_type = 'user' where id = 'a0000000-0000-0000-0000-000000000001';

select throws_ok(
  $$delete from auth.users where id = 'b0000000-0000-0000-0000-000000000002'$$,
  'PT409',
  null,
  'deleting the last admin account is blocked'
);

select throws_ok(
  $$delete from public.profiles where id = 'b0000000-0000-0000-0000-000000000002'$$,
  'PT409',
  null,
  'deleting the last admin profile directly is blocked'
);

select lives_ok(
  $$delete from auth.users where id = 'c0000000-0000-0000-0000-000000000003'$$,
  'deleting a regular user still works'
);

update public.profiles set user_type = 'admin' where id = 'a0000000-0000-0000-0000-000000000001';

select lives_ok(
  $$delete from auth.users where id = 'b0000000-0000-0000-0000-000000000002'$$,
  'an admin account can be deleted while another admin remains'
);

select throws_ok(
  $$update public.profiles set avatar_path = 'someone-else.jpg' where id = 'a0000000-0000-0000-0000-000000000001'$$,
  '23514',
  null,
  'avatar_path must be the profile''s own file'
);

select throws_ok(
  $$update public.profiles set avatar_path = 'c0000000-0000-0000-0000-000000000003.jpg' where id = 'a0000000-0000-0000-0000-000000000001'$$,
  '23514',
  null,
  'avatar_path cannot point at another user''s file'
);

select lives_ok(
  $$update public.profiles set avatar_path = 'a0000000-0000-0000-0000-000000000001.jpg' where id = 'a0000000-0000-0000-0000-000000000001'$$,
  'avatar_path can be the profile''s own file'
);

select * from finish();

rollback;
