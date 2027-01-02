begin;

create extension if not exists pgtap with schema extensions;

select plan(12);

insert into auth.users (id, email, raw_user_meta_data) values
  ('00000000-0000-0000-0000-000000000001', 'owner@example.test', '{"first_name": "Owner", "last_name": "Tester"}'),
  ('00000000-0000-0000-0000-000000000002', 'helper@example.test', '{"first_name": "Helper", "last_name": "Tester"}');

insert into public.profiles (id, first_name, last_name) values
  ('00000000-0000-0000-0000-000000000001', 'Owner', 'Tester'),
  ('00000000-0000-0000-0000-000000000002', 'Helper', 'Tester')
on conflict (id) do update set first_name = excluded.first_name, last_name = excluded.last_name;

insert into public.pets (id, name, pet_type, status_updated_by) values
  ('00000000-0000-0000-0000-0000000000a1', 'Puffy', 'dog', '00000000-0000-0000-0000-000000000002'),
  ('00000000-0000-0000-0000-0000000000a2', 'Haku', 'cat', null);

insert into public.chore_schedules (id, pet_id, chore_type, frequency, times_of_day, assigned_to, created_by) values
  ('00000000-0000-0000-0000-0000000000b1', '00000000-0000-0000-0000-0000000000a1', 'walk', 'daily', array['07:00']::time[],
   '00000000-0000-0000-0000-000000000002', '00000000-0000-0000-0000-000000000002'),
  ('00000000-0000-0000-0000-0000000000b2', '00000000-0000-0000-0000-0000000000a2', 'feed', 'daily', array['08:00']::time[], null, null);

insert into public.chores (id, pet_id, schedule_id, chore_type, due_at, scheduled_for, created_by, assigned_to, completed_at, completed_by) values
  ('00000000-0000-0000-0000-0000000000c1', '00000000-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000b1',
   'walk', '2027-01-01 07:00-08', '2027-01-01 07:00-08', '00000000-0000-0000-0000-000000000002', '00000000-0000-0000-0000-000000000002',
   '2027-01-01 07:30-08', '00000000-0000-0000-0000-000000000002'),
  ('00000000-0000-0000-0000-0000000000c2', '00000000-0000-0000-0000-0000000000a2', '00000000-0000-0000-0000-0000000000b2',
   'feed', '2027-01-01 08:00-08', '2027-01-01 08:00-08', null, null, null, null);

insert into public.posts (id, user_id, pet_id, photo_path) values
  ('00000000-0000-0000-0000-0000000000d1', '00000000-0000-0000-0000-000000000002', '00000000-0000-0000-0000-0000000000a2', 'p/helper.jpg'),
  ('00000000-0000-0000-0000-0000000000d2', '00000000-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'p/puffy.jpg');

delete from public.chore_schedules where id = '00000000-0000-0000-0000-0000000000b2';

select is(
  (select schedule_id from public.chores where id = '00000000-0000-0000-0000-0000000000c2'),
  null,
  'deleting a schedule keeps its chores and clears their schedule'
);

delete from auth.users where id = '00000000-0000-0000-0000-000000000002';

select is(
  (select count(*)::int from public.profiles where id = '00000000-0000-0000-0000-000000000002'),
  0,
  'deleting an auth user deletes their profile'
);
select is(
  (select count(*)::int from public.posts where id = '00000000-0000-0000-0000-0000000000d1'),
  0,
  'deleting a profile deletes their posts'
);
select is(
  (select status_updated_by from public.pets where id = '00000000-0000-0000-0000-0000000000a1'),
  null,
  'deleting a profile clears who last updated a pet status'
);
select is(
  (select row(assigned_to, created_by)::text from public.chore_schedules where id = '00000000-0000-0000-0000-0000000000b1'),
  row(null::uuid, null::uuid)::text,
  'deleting a profile keeps their schedules and clears assignee and creator'
);
select is(
  (select row(created_by, assigned_to, completed_by)::text from public.chores where id = '00000000-0000-0000-0000-0000000000c1'),
  row(null::uuid, null::uuid, null::uuid)::text,
  'deleting a profile keeps their chores and clears creator, assignee and completer'
);
select isnt(
  (select completed_at from public.chores where id = '00000000-0000-0000-0000-0000000000c1'),
  null,
  'a chore finished by a deleted profile stays completed'
);

delete from public.pets where id = '00000000-0000-0000-0000-0000000000a1';

select is(
  (select count(*)::int from public.chore_schedules where pet_id = '00000000-0000-0000-0000-0000000000a1'),
  0,
  'deleting a pet deletes its schedules'
);
select is(
  (select count(*)::int from public.chores where pet_id = '00000000-0000-0000-0000-0000000000a1'),
  0,
  'deleting a pet deletes its chores'
);
select is(
  (select count(*)::int from public.posts where pet_id = '00000000-0000-0000-0000-0000000000a1'),
  0,
  'deleting a pet deletes its posts'
);
select is(
  (select count(*)::int from public.chores where pet_id = '00000000-0000-0000-0000-0000000000a2'),
  1,
  'deleting a pet leaves other pets chores alone'
);
select is(
  (select count(*)::int from public.profiles where id = '00000000-0000-0000-0000-000000000001'),
  1,
  'deleting a pet leaves profiles alone'
);

select * from finish();

rollback;
