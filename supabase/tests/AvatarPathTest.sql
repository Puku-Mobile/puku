begin;

create extension if not exists pgtap with schema extensions;

select plan(5);

insert into auth.users (id, email, raw_user_meta_data)
values
  ('a0000000-0000-0000-0000-000000000001', 'ann@example.com', '{"first_name": "Ann", "last_name": "A"}'),
  ('b0000000-0000-0000-0000-000000000002', 'bo@example.com', '{"first_name": "Bo", "last_name": "B"}');

set local role service_role;

select lives_ok(
  $$update public.profiles set avatar_path = 'a0000000-0000-0000-0000-000000000001.jpg' where id = 'a0000000-0000-0000-0000-000000000001'$$,
  'avatar_path can be the profile''s own jpg'
);

select throws_ok(
  $$update public.profiles set avatar_path = 'b0000000-0000-0000-0000-000000000002.jpg' where id = 'a0000000-0000-0000-0000-000000000001'$$,
  '23514',
  null,
  'avatar_path cannot point at another user''s file'
);

select throws_ok(
  $$update public.profiles set avatar_path = 'a0000000-0000-0000-0000-000000000001.png' where id = 'a0000000-0000-0000-0000-000000000001'$$,
  '23514',
  null,
  'avatar_path must be a jpg'
);

select lives_ok(
  $$update public.profiles set avatar_path = null where id = 'a0000000-0000-0000-0000-000000000001'$$,
  'avatar_path can be cleared'
);

reset role;

update public.profiles set user_type = 'admin' where id = 'a0000000-0000-0000-0000-000000000001';

select lives_ok(
  $$update public.profiles set user_type = 'user' where id = 'a0000000-0000-0000-0000-000000000001'$$,
  'the only admin can be demoted by hand'
);

select * from finish();

rollback;
