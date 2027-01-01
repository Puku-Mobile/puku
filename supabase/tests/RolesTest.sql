begin;

create extension if not exists pgtap with schema extensions;

select plan(32);

insert into auth.users (id, email, raw_user_meta_data)
values
  ('a0000000-0000-0000-0000-000000000001', 'admin@example.com', '{"first_name": "Ann", "last_name": "Admin"}'),
  ('b0000000-0000-0000-0000-000000000002', 'user@example.com', '{"first_name": "Uma", "last_name": "User"}'),
  ('c0000000-0000-0000-0000-000000000003', 'other@example.com', '{"first_name": "Otto", "last_name": "Other"}');

update public.profiles set user_type = 'admin' where id = 'a0000000-0000-0000-0000-000000000001';

create function pg_temp.act_as(user_id uuid)
returns void
language sql
as $$
  select set_config('request.jwt.claims', json_build_object('sub', user_id, 'role', 'authenticated')::text, true);
$$;

select ok(
  not has_table_privilege('authenticated', 'public.profiles', 'insert'),
  'authenticated users cannot insert profiles'
);

select ok(
  not has_table_privilege('authenticated', 'public.profiles', 'delete'),
  'authenticated users cannot delete profiles'
);

select ok(
  not has_column_privilege('authenticated', 'public.profiles', 'user_type', 'update'),
  'authenticated users cannot update user_type'
);

select ok(
  not has_column_privilege('authenticated', 'public.profiles', 'id', 'update')
    and not has_column_privilege('authenticated', 'public.profiles', 'created_at', 'update'),
  'authenticated users cannot update id or created_at'
);

select ok(
  has_column_privilege('authenticated', 'public.profiles', 'first_name', 'update')
    and has_column_privilege('authenticated', 'public.profiles', 'last_name', 'update')
    and has_column_privilege('authenticated', 'public.profiles', 'avatar_path', 'update'),
  'authenticated users hold the update privilege on names and avatar; the own-row policy comes with the RLS ticket'
);

select ok(
  not has_schema_privilege('authenticated', 'private', 'usage')
    and not has_schema_privilege('anon', 'private', 'usage'),
  'API roles cannot reach the private helper schema'
);

select ok(
  not has_function_privilege('authenticated', 'private.lock_admin_roles()', 'execute')
    and not has_function_privilege('authenticated', 'private.other_admin_exists(uuid)', 'execute')
    and not has_function_privilege('authenticated', 'private.lock_admin_roles_before_account_delete()', 'execute'),
  'authenticated users cannot call the internal admin helpers'
);

select pg_temp.act_as('b0000000-0000-0000-0000-000000000002');
set local role authenticated;

select throws_ok(
  $$update public.profiles set user_type = 'admin' where id = 'b0000000-0000-0000-0000-000000000002'$$,
  '42501',
  null,
  'a regular user cannot make themselves admin'
);

select is(public.is_admin(), false, 'is_admin is false for a regular user');

select throws_ok(
  $$select public.set_user_role('b0000000-0000-0000-0000-000000000002', 'admin')$$,
  '42501',
  null,
  'a regular user cannot call set_user_role on themselves'
);

select throws_ok(
  $$select public.set_user_role('a0000000-0000-0000-0000-000000000001', 'user')$$,
  '42501',
  null,
  'a regular user cannot demote an admin'
);

select throws_ok(
  $$select public.set_user_role('d0000000-0000-0000-0000-000000000004', 'admin')$$,
  '42501',
  null,
  'a regular user gets forbidden, not not-found, for a missing user'
);

reset role;
select pg_temp.act_as('a0000000-0000-0000-0000-000000000001');
set local role authenticated;

select is(public.is_admin(), true, 'is_admin is true for an admin');

select lives_ok(
  $$select public.set_user_role('b0000000-0000-0000-0000-000000000002', 'admin')$$,
  'an admin can promote a user'
);

reset role;

select is(
  (select user_type::text from public.profiles where id = 'b0000000-0000-0000-0000-000000000002'),
  'admin',
  'the promoted user is now an admin'
);

select pg_temp.act_as('a0000000-0000-0000-0000-000000000001');
set local role authenticated;

select lives_ok(
  $$select public.set_user_role('b0000000-0000-0000-0000-000000000002', 'user')$$,
  'an admin can demote another admin'
);

select throws_ok(
  $$select public.set_user_role('a0000000-0000-0000-0000-000000000001', 'user')$$,
  'PT409',
  null,
  'the last admin cannot be demoted'
);

select throws_ok(
  $$select public.set_user_role('d0000000-0000-0000-0000-000000000004', 'admin')$$,
  'PT404',
  null,
  'changing the role of a missing user reports not found'
);

select throws_ok(
  $$select public.set_user_role('b0000000-0000-0000-0000-000000000002', null)$$,
  '22004',
  null,
  'a missing role is rejected'
);

select lives_ok(
  $$select public.set_user_role('a0000000-0000-0000-0000-000000000001', 'admin')$$,
  'setting an admin to admin again is allowed'
);

reset role;

update public.profiles set user_type = 'admin' where id = 'b0000000-0000-0000-0000-000000000002';

select pg_temp.act_as('a0000000-0000-0000-0000-000000000001');
set local role authenticated;

select lives_ok(
  $$select public.set_user_role('a0000000-0000-0000-0000-000000000001', 'user')$$,
  'an admin can demote themselves while another admin remains'
);

select throws_ok(
  $$select public.set_user_role('c0000000-0000-0000-0000-000000000003', 'admin')$$,
  '42501',
  null,
  'a demoted admin can no longer change roles'
);

reset role;

select throws_ok(
  $$update public.profiles set user_type = 'user' where id = 'b0000000-0000-0000-0000-000000000002'$$,
  'PT409',
  null,
  'a direct update cannot demote the last admin'
);

select set_config('request.jwt.claims', '', true);
set local role anon;

select throws_ok(
  $$select public.is_admin()$$,
  '42501',
  null,
  'anon cannot call is_admin'
);

select throws_ok(
  $$select public.set_user_role('c0000000-0000-0000-0000-000000000003', 'admin')$$,
  '42501',
  null,
  'anon cannot call set_user_role'
);

reset role;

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

select lives_ok(
  $$update public.profiles set avatar_path = 'a0000000-0000-0000-0000-000000000001.jpg' where id = 'a0000000-0000-0000-0000-000000000001'$$,
  'avatar_path can be the profile''s own file'
);

select ok(
  (select prosecdef from pg_proc where oid = 'public.set_user_role(uuid, public.user_type)'::regprocedure)
    and (select prosecdef from pg_proc where oid = 'public.is_admin()'::regprocedure)
    and (select prosecdef from pg_proc where oid = 'private.keep_one_admin()'::regprocedure),
  'is_admin, set_user_role and keep_one_admin run as security definer'
);

select * from finish();

rollback;
