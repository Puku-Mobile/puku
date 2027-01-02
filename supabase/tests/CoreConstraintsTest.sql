begin;

create extension if not exists pgtap with schema extensions;

select plan(33);

insert into auth.users (id, email, raw_user_meta_data)
values ('00000000-0000-0000-0000-000000000001', 'owner@example.test', '{"first_name": "Owner", "last_name": "Tester"}');

insert into public.profiles (id, first_name, last_name)
values ('00000000-0000-0000-0000-000000000001', 'Owner', 'Tester')
on conflict (id) do update set first_name = excluded.first_name, last_name = excluded.last_name;

insert into public.pets (id, name, pet_type)
values ('00000000-0000-0000-0000-0000000000a1', 'Puffy', 'dog');

select throws_like(
  $$ insert into public.profiles (id, first_name, last_name) values ('00000000-0000-0000-0000-000000000099', 'No', 'User') $$,
  '%profiles_id_fkey%',
  'a profile needs a matching auth user'
);
select throws_like(
  $$ update public.profiles set first_name = '  ' where id = '00000000-0000-0000-0000-000000000001' $$,
  '%profiles_first_name_not_blank%',
  'first name cannot be blank'
);
select throws_like(
  $$ update public.profiles set first_name = E'\t\n' where id = '00000000-0000-0000-0000-000000000001' $$,
  '%profiles_first_name_not_blank%',
  'first name cannot be only tabs and newlines'
);
select throws_like(
  $$ insert into public.pets (name, pet_type) values (E'\t', 'cat') $$,
  '%pets_name_not_blank%',
  'pet name cannot be only a tab'
);
select throws_like(
  $$ insert into public.pets (name, pet_type) values ('', 'cat') $$,
  '%pets_name_not_blank%',
  'pet name cannot be blank'
);
select throws_ok(
  $$ insert into public.pets (name, pet_type) values ('Bird', 'bird') $$,
  '22P02',
  null,
  'pet type must be a known value'
);

select lives_ok(
  $$ insert into public.chore_schedules (pet_id, chore_type, frequency, times_of_day)
     values ('00000000-0000-0000-0000-0000000000a1', 'feed', 'daily', array['08:00', '18:00']::time[]) $$,
  'a daily schedule with times is accepted'
);
select lives_ok(
  $$ insert into public.chore_schedules (pet_id, chore_type, frequency, times_of_day, days_of_week)
     values ('00000000-0000-0000-0000-0000000000a1', 'bathe', 'weekly', array['10:00']::time[], array[0, 6]::smallint[]) $$,
  'a weekly schedule with days 0-6 is accepted'
);
select lives_ok(
  $$ insert into public.chore_schedules (pet_id, chore_type, frequency, times_of_day, day_of_month)
     values ('00000000-0000-0000-0000-0000000000a1', 'medicine', 'monthly', array['09:00']::time[], 31) $$,
  'a monthly schedule on day 31 is accepted'
);

select throws_like(
  $$ insert into public.chore_schedules (pet_id, chore_type, frequency, times_of_day)
     values ('00000000-0000-0000-0000-0000000000a1', 'feed', 'daily', array[]::time[]) $$,
  '%chore_schedules_times_of_day_valid%',
  'a schedule needs at least one time'
);
select throws_like(
  $$ insert into public.chore_schedules (pet_id, chore_type, frequency, times_of_day)
     values ('00000000-0000-0000-0000-0000000000a1', 'feed', 'daily', array['08:00', null]::time[]) $$,
  '%chore_schedules_times_of_day_valid%',
  'a schedule time cannot be null'
);
select throws_like(
  $$ insert into public.chore_schedules (pet_id, chore_type, frequency, times_of_day)
     values ('00000000-0000-0000-0000-0000000000a1', 'feed', 'daily', array['24:00']::time[]) $$,
  '%chore_schedules_times_of_day_valid%',
  'a schedule time cannot be 24:00, which would land on the next day'
);
select throws_like(
  $$ insert into public.chore_schedules (pet_id, chore_type, frequency, times_of_day)
     values ('00000000-0000-0000-0000-0000000000a1', 'feed', 'daily', '{{08:00}}'::time[]) $$,
  '%chore_schedules_times_of_day_valid%',
  'schedule times must be a flat list'
);
select throws_like(
  $$ insert into public.chore_schedules (pet_id, chore_type, frequency, times_of_day, days_of_week)
     values ('00000000-0000-0000-0000-0000000000a1', 'walk', 'weekly', array['08:00']::time[], '{{1}}'::smallint[]) $$,
  '%chore_schedules_weekly_shape%',
  'weekly days must be a flat list'
);
select throws_like(
  $$ insert into public.chore_schedules (pet_id, chore_type, frequency, times_of_day, days_of_week)
     values ('00000000-0000-0000-0000-0000000000a1', 'feed', 'daily', array['08:00']::time[], array[1]::smallint[]) $$,
  '%chore_schedules_daily_shape%',
  'a daily schedule cannot have days of the week'
);
select throws_like(
  $$ insert into public.chore_schedules (pet_id, chore_type, frequency, times_of_day, day_of_month)
     values ('00000000-0000-0000-0000-0000000000a1', 'feed', 'daily', array['08:00']::time[], 1) $$,
  '%chore_schedules_daily_shape%',
  'a daily schedule cannot have a day of the month'
);
select throws_like(
  $$ insert into public.chore_schedules (pet_id, chore_type, frequency, times_of_day)
     values ('00000000-0000-0000-0000-0000000000a1', 'walk', 'weekly', array['08:00']::time[]) $$,
  '%chore_schedules_weekly_shape%',
  'a weekly schedule needs days of the week'
);
select throws_like(
  $$ insert into public.chore_schedules (pet_id, chore_type, frequency, times_of_day, days_of_week)
     values ('00000000-0000-0000-0000-0000000000a1', 'walk', 'weekly', array['08:00']::time[], array[]::smallint[]) $$,
  '%chore_schedules_weekly_shape%',
  'a weekly schedule cannot have an empty day list'
);
select throws_like(
  $$ insert into public.chore_schedules (pet_id, chore_type, frequency, times_of_day, days_of_week)
     values ('00000000-0000-0000-0000-0000000000a1', 'walk', 'weekly', array['08:00']::time[], array[7]::smallint[]) $$,
  '%chore_schedules_weekly_shape%',
  'weekly days must be between 0 and 6'
);
select throws_like(
  $$ insert into public.chore_schedules (pet_id, chore_type, frequency, times_of_day, days_of_week)
     values ('00000000-0000-0000-0000-0000000000a1', 'walk', 'weekly', array['08:00']::time[], array[1, null]::smallint[]) $$,
  '%chore_schedules_weekly_shape%',
  'weekly days cannot contain null'
);
select throws_like(
  $$ insert into public.chore_schedules (pet_id, chore_type, frequency, times_of_day)
     values ('00000000-0000-0000-0000-0000000000a1', 'brush', 'monthly', array['08:00']::time[]) $$,
  '%chore_schedules_monthly_shape%',
  'a monthly schedule needs a day of the month'
);
select throws_like(
  $$ insert into public.chore_schedules (pet_id, chore_type, frequency, times_of_day, day_of_month)
     values ('00000000-0000-0000-0000-0000000000a1', 'brush', 'monthly', array['08:00']::time[], 0) $$,
  '%chore_schedules_monthly_shape%',
  'day of the month must be at least 1'
);
select throws_like(
  $$ insert into public.chore_schedules (pet_id, chore_type, frequency, times_of_day, day_of_month)
     values ('00000000-0000-0000-0000-0000000000a1', 'brush', 'monthly', array['08:00']::time[], 32) $$,
  '%chore_schedules_monthly_shape%',
  'day of the month must be at most 31'
);

insert into public.chore_schedules (id, pet_id, chore_type, frequency, times_of_day)
values ('00000000-0000-0000-0000-0000000000b1', '00000000-0000-0000-0000-0000000000a1', 'walk', 'daily', array['07:00']::time[]);

insert into public.chores (pet_id, schedule_id, chore_type, due_at, scheduled_for)
values ('00000000-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000b1', 'walk', '2027-01-01 07:00-08', '2027-01-01 07:00-08');

select throws_like(
  $$ insert into public.chores (pet_id, schedule_id, chore_type, due_at, scheduled_for)
     values ('00000000-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000b1', 'walk', '2027-01-01 07:00-08', '2027-01-01 07:00-08') $$,
  '%chores_schedule_id_scheduled_for_key%',
  'a schedule cannot create two chores for the same time'
);
insert into public.pets (id, name, pet_type)
values ('00000000-0000-0000-0000-0000000000a2', 'Haku', 'cat');

select throws_like(
  $$ insert into public.chores (pet_id, schedule_id, chore_type, due_at, scheduled_for)
     values ('00000000-0000-0000-0000-0000000000a2', '00000000-0000-0000-0000-0000000000b1', 'walk', '2027-01-02 07:00-08', '2027-01-02 07:00-08') $$,
  '%chores_schedule_fkey%',
  'a scheduled chore must belong to the schedule''s pet'
);
select throws_like(
  $$ insert into public.chores (pet_id, schedule_id, chore_type, due_at, scheduled_for)
     values ('00000000-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000b1', 'feed', '2027-01-02 07:00-08', '2027-01-02 07:00-08') $$,
  '%chores_schedule_fkey%',
  'a scheduled chore must have the schedule''s chore type'
);

update public.chore_schedules
set pet_id = '00000000-0000-0000-0000-0000000000a2', chore_type = 'brush'
where id = '00000000-0000-0000-0000-0000000000b1';

select is(
  (select row(pet_id, chore_type)::text from public.chores where schedule_id = '00000000-0000-0000-0000-0000000000b1'),
  row('00000000-0000-0000-0000-0000000000a2'::uuid, 'brush'::public.chore_type)::text,
  'changing a schedule''s pet or chore type updates its chores'
);

select lives_ok(
  $$ insert into public.chores (pet_id, chore_type, due_at) values
       ('00000000-0000-0000-0000-0000000000a1', 'walk', '2027-01-01 07:00-08'),
       ('00000000-0000-0000-0000-0000000000a1', 'walk', '2027-01-01 07:00-08') $$,
  'one-off chores at the same time are allowed'
);
select throws_like(
  $$ insert into public.chores (pet_id, chore_type, due_at, completed_by)
     values ('00000000-0000-0000-0000-0000000000a1', 'feed', now(), '00000000-0000-0000-0000-000000000001') $$,
  '%chores_completed_by_requires_completed_at%',
  'a chore cannot have a completer without a completion time'
);
select lives_ok(
  $$ insert into public.chores (pet_id, chore_type, due_at, completed_at, completed_by)
     values ('00000000-0000-0000-0000-0000000000a1', 'feed', now(), now(), '00000000-0000-0000-0000-000000000001') $$,
  'a completed chore with a completer is accepted'
);

select lives_ok(
  $$ insert into public.posts (user_id, pet_id, photo_path, caption)
     values ('00000000-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'p/1.jpg', repeat('a', 500)) $$,
  'a 500 character caption is accepted'
);
select throws_like(
  $$ insert into public.posts (user_id, pet_id, photo_path, caption)
     values ('00000000-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'p/2.jpg', repeat('a', 501)) $$,
  '%posts_caption_max_length%',
  'a caption longer than 500 characters is rejected'
);

select throws_like(
  $$ insert into public.posts (user_id, pet_id, photo_path)
     values ('00000000-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'p/1.jpg') $$,
  '%posts_photo_path_key%',
  'two posts cannot share one photo'
);

select * from finish();

rollback;
