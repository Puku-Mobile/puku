begin;

create extension if not exists pgtap with schema extensions;

select plan(38);

set local timezone = 'UTC';

insert into auth.users (id, email, raw_user_meta_data)
values
  ('a0000000-0000-0000-0000-000000000001', 'creator@example.com', '{"first_name": "Cara", "last_name": "Creator"}'),
  ('b0000000-0000-0000-0000-000000000002', 'walker@example.com', '{"first_name": "Will", "last_name": "Walker"}');

insert into public.pets (id, name, pet_type)
values ('d0000000-0000-0000-0000-000000000001', 'Test Dog', 'dog');

insert into public.chore_schedules
  (id, pet_id, chore_type, frequency, times_of_day, days_of_week, day_of_month, assigned_to, notes, is_active, created_by, created_at)
values
  ('50000000-0000-0000-0000-000000000001', 'd0000000-0000-0000-0000-000000000001', 'feed', 'daily', array['08:00', '18:00']::time[], null, null, 'b0000000-0000-0000-0000-000000000002', 'One scoop', true, 'a0000000-0000-0000-0000-000000000001', '2026-01-01'),
  ('50000000-0000-0000-0000-000000000002', 'd0000000-0000-0000-0000-000000000001', 'walk', 'weekly', array['07:00']::time[], array[1, 4]::smallint[], null, null, null, true, 'a0000000-0000-0000-0000-000000000001', '2026-01-01'),
  ('50000000-0000-0000-0000-000000000003', 'd0000000-0000-0000-0000-000000000001', 'bathe', 'monthly', array['10:00']::time[], null, 31, null, null, true, 'a0000000-0000-0000-0000-000000000001', '2026-01-01'),
  ('50000000-0000-0000-0000-000000000004', 'd0000000-0000-0000-0000-000000000001', 'brush', 'daily', array['09:00']::time[], null, null, null, null, false, 'a0000000-0000-0000-0000-000000000001', '2026-01-01');

create function pg_temp.chores_for(schedule uuid)
returns int
language sql
as $$ select count(*)::int from public.chores where schedule_id = schedule $$;

create function pg_temp.generate_days(first_day date, last_day date)
returns void
language sql
as $$ select public.generate_chores_for_date(d::date) from generate_series(first_day, last_day, interval '1 day') d $$;

select ok(
  not has_function_privilege('anon', 'public.generate_chores_for_date(date)', 'execute')
    and not has_function_privilege('authenticated', 'public.generate_chores_for_date(date)', 'execute'),
  'only the server can generate chores'
);

select ok(
  has_function_privilege('service_role', 'public.generate_chores_for_date(date)', 'execute'),
  'the server role can generate chores'
);

select is(public.generate_chores_for_date('2027-03-10'), 2, 'a Wednesday creates only the two daily feeds and returns how many were made');

select results_eq(
  $$ select due_at from public.chores where schedule_id = '50000000-0000-0000-0000-000000000001' order by due_at $$,
  $$ values ('2027-03-10 16:00+00'::timestamptz), ('2027-03-11 02:00+00'::timestamptz) $$,
  'a daily schedule with two times creates two chores at 8 AM and 6 PM Los Angeles time'
);

select results_eq(
  $$ select pet_id, chore_type::text, created_by, assigned_to, notes, scheduled_for = due_at, completed_at
     from public.chores where schedule_id = '50000000-0000-0000-0000-000000000001' order by due_at limit 1 $$,
  $$ values ('d0000000-0000-0000-0000-000000000001'::uuid, 'feed', 'a0000000-0000-0000-0000-000000000001'::uuid,
             'b0000000-0000-0000-0000-000000000002'::uuid, 'One scoop', true, null::timestamptz) $$,
  'a chore copies the pet, type, creator, assignee and notes, and starts unfinished at its scheduled time'
);

select is(pg_temp.chores_for('50000000-0000-0000-0000-000000000004'), 0, 'a paused schedule creates no chores');

select is(public.generate_chores_for_date('2027-03-10'), 0, 'running the same date again creates nothing');

delete from public.chores where schedule_id = '50000000-0000-0000-0000-000000000001' and due_at = '2027-03-10 16:00+00';

select is(public.generate_chores_for_date('2027-03-10'), 0, 'running again does not bring back a chore someone deleted');

select pg_temp.generate_days('2027-03-08', '2027-03-14');

select results_eq(
  $$ select (due_at at time zone 'America/Los_Angeles')::date from public.chores
     where schedule_id = '50000000-0000-0000-0000-000000000002' order by due_at $$,
  $$ values ('2027-03-08'::date), ('2027-03-11'::date) $$,
  'a Monday and Thursday schedule creates chores only on Monday and Thursday'
);

select pg_temp.generate_days('2027-02-01', '2027-05-31');

select results_eq(
  $$ select (due_at at time zone 'America/Los_Angeles')::date from public.chores
     where schedule_id = '50000000-0000-0000-0000-000000000003' order by due_at $$,
  $$ values ('2027-03-31'::date), ('2027-05-31'::date) $$,
  'a schedule on the 31st skips February and 30-day months'
);

select ok(
  exists (select 1 from public.chore_schedule_generations
          where schedule_id = '50000000-0000-0000-0000-000000000001' and generated_for = '2027-05-31'),
  'each schedule records every day it was generated for'
);

select is(
  (select count(*)::int from public.chore_schedule_generations where schedule_id = '50000000-0000-0000-0000-000000000004'),
  0,
  'a paused schedule is not marked as generated'
);

select is(public.generate_chores_for_date('2027-06-30'), 2, 'a later day can be generated first');

select is(public.generate_chores_for_date('2027-06-29'), 2, 'an earlier day is still generated after a later one');

update public.chores set due_at = '2027-05-21 22:00+00'
where schedule_id = '50000000-0000-0000-0000-000000000001' and scheduled_for = '2027-05-20 15:00+00';

delete from public.chore_schedule_generations
where schedule_id = '50000000-0000-0000-0000-000000000001' and generated_for = '2027-05-20';

select is(public.generate_chores_for_date('2027-05-20'), 0, 'a chore moved to another day is not created again');

select throws_ok(
  $$ insert into public.chores (pet_id, schedule_id, chore_type, due_at)
     values ('d0000000-0000-0000-0000-000000000001', '50000000-0000-0000-0000-000000000001', 'feed', now()) $$,
  '23514',
  null,
  'a chore from a schedule must record its scheduled time'
);

select lives_ok(
  $$ insert into public.chores (pet_id, chore_type, due_at) values ('d0000000-0000-0000-0000-000000000001', 'greenie', now()) $$,
  'a one-off chore needs no scheduled time'
);

insert into public.chore_schedules
  (id, pet_id, chore_type, frequency, times_of_day, is_active, created_by, created_at)
values
  ('50000000-0000-0000-0000-000000000005', 'd0000000-0000-0000-0000-000000000001', 'medicine', 'daily', array['02:30', '01:30']::time[], true, 'a0000000-0000-0000-0000-000000000001', '2026-01-01');

select public.generate_chores_for_date('2027-03-14');

select results_eq(
  $$ select to_char(due_at at time zone 'America/Los_Angeles', 'HH24:MI') from public.chores
     where schedule_id = '50000000-0000-0000-0000-000000000005' order by due_at $$,
  $$ values ('01:30'), ('03:30') $$,
  'on the spring-forward day, 2:30 AM does not exist and becomes 3:30 AM'
);

select public.generate_chores_for_date('2027-11-07');

select results_eq(
  $$ select due_at from public.chores
     where schedule_id = '50000000-0000-0000-0000-000000000005'
       and due_at >= '2027-11-07 07:00+00' and due_at < '2027-11-08 08:00+00'
     order by due_at $$,
  $$ values ('2027-11-07 09:30+00'::timestamptz), ('2027-11-07 10:30+00'::timestamptz) $$,
  'on the fall-back day, 1:30 AM happens twice and the chore uses the second one'
);

insert into public.chore_schedules
  (id, pet_id, chore_type, frequency, times_of_day, is_active, created_by, created_at)
values
  ('50000000-0000-0000-0000-000000000006', 'd0000000-0000-0000-0000-000000000001', 'greenie', 'daily', array['08:00', '18:00']::time[], true, 'a0000000-0000-0000-0000-000000000001', '2027-06-15 12:00 America/Los_Angeles');

select public.generate_chores_for_date('2027-06-15');

select results_eq(
  $$ select to_char(due_at at time zone 'America/Los_Angeles', 'HH24:MI') from public.chores
     where schedule_id = '50000000-0000-0000-0000-000000000006' $$,
  $$ values ('18:00') $$,
  'a schedule created at noon only gets that day''s remaining chores'
);

select public.generate_chores_for_date('2027-06-14');

select is(pg_temp.chores_for('50000000-0000-0000-0000-000000000006'), 1, 'a schedule gets no chores for days before it was created');

insert into public.chore_schedules
  (id, pet_id, chore_type, frequency, times_of_day, is_active, created_by, created_at)
values
  ('50000000-0000-0000-0000-000000000007', 'd0000000-0000-0000-0000-000000000001', 'wash_food_bowls', 'daily', array['23:59']::time[], true, 'a0000000-0000-0000-0000-000000000001', '2026-01-01');

select is(public.family_date('2027-03-10 03:00+00'), '2027-03-09'::date, 'the family date is the date in Los Angeles, not in UTC');

select is(public.family_date('2027-03-10 09:00+00'), '2027-03-10'::date, 'the family date moves on at midnight in Los Angeles');

select public.generate_chores_for_recent_days('2027-09-10');

select is(pg_temp.chores_for('50000000-0000-0000-0000-000000000007'), 8, 'the hourly job fills in today and each of the 7 days before it');

select results_eq(
  $$ select min((due_at at time zone 'America/Los_Angeles')::date), max((due_at at time zone 'America/Los_Angeles')::date)
     from public.chores where schedule_id = '50000000-0000-0000-0000-000000000007' $$,
  $$ values ('2027-09-03'::date, '2027-09-10'::date) $$,
  'catching up reaches back exactly 7 days'
);

select is(public.generate_chores_for_recent_days('2027-09-10'), 0, 'catching up twice creates nothing');

select public.generate_recent_chores();

select ok(
  exists (select 1 from public.chore_schedule_generations
          where schedule_id = '50000000-0000-0000-0000-000000000007'
            and generated_for = public.family_date(now())),
  'the hourly job generates for today''s family date'
);

update public.chore_schedules set is_active = false where id = '50000000-0000-0000-0000-000000000007';

delete from public.chore_schedule_generations
where schedule_id = '50000000-0000-0000-0000-000000000007' and generated_for > public.family_date(now()) - 8;

delete from public.chores
where schedule_id = '50000000-0000-0000-0000-000000000007' and scheduled_for > now() - interval '9 days';

update public.chore_schedules set is_active = true where id = '50000000-0000-0000-0000-000000000007';

select public.generate_recent_chores();

select is(
  (select count(*)::int from public.chores
   where schedule_id = '50000000-0000-0000-0000-000000000007' and scheduled_for > now() - interval '9 days'),
  0,
  'a resumed schedule gets no chores for today or the days it was paused'
);

select public.generate_chores_for_date(public.family_date(now()) + 1);

select is(
  (select count(*)::int from public.chores
   where schedule_id = '50000000-0000-0000-0000-000000000007' and scheduled_for > now() - interval '9 days'),
  1,
  'a resumed schedule picks back up the next day'
);

insert into public.chore_schedules
  (id, pet_id, chore_type, frequency, times_of_day, days_of_week, is_active, created_by, created_at)
values
  ('50000000-0000-0000-0000-000000000009', 'd0000000-0000-0000-0000-000000000001', 'brush', 'weekly', array['00:01']::time[],
   array[extract(dow from public.family_date(now()))::smallint], true, 'a0000000-0000-0000-0000-000000000001', '2026-01-01');

select public.generate_recent_chores();

update public.chore_schedules set days_of_week = array[0, 1, 2, 3, 4, 5, 6]::smallint[]
where id = '50000000-0000-0000-0000-000000000009';

select public.generate_recent_chores();

select is(pg_temp.chores_for('50000000-0000-0000-0000-000000000009'), 2, 'editing a schedule creates no chores for past days');

select public.generate_chores_for_date(public.family_date(now()) + 1);

select is(pg_temp.chores_for('50000000-0000-0000-0000-000000000009'), 3, 'an edited schedule uses its new days from the next day');

select ok(
  not has_function_privilege('service_role', 'public.skip_recent_days_on_resume()', 'execute')
    and not has_function_privilege('service_role', 'public.skip_past_days_on_edit()', 'execute'),
  'nobody can call the trigger functions directly'
);

select ok(
  not has_function_privilege('anon', 'public.generate_recent_chores()', 'execute')
    and not has_function_privilege('authenticated', 'public.generate_recent_chores()', 'execute')
    and not has_function_privilege('anon', 'public.generate_chores_for_recent_days(date)', 'execute')
    and not has_function_privilege('authenticated', 'public.generate_chores_for_recent_days(date)', 'execute'),
  'only the server can run the hourly job'
);

select ok(
  not has_table_privilege('anon', 'public.chore_schedule_generations', 'select, insert, update, delete')
    and not has_table_privilege('authenticated', 'public.chore_schedule_generations', 'select, insert, update, delete'),
  'only the server can see which days were generated'
);

select is(
  (select schedule from cron.job where jobname = 'generate-recent-chores'),
  '5 * * * *',
  'the job runs every hour at five past'
);

select is(
  (select command from cron.job where jobname = 'generate-recent-chores'),
  'select public.generate_recent_chores()',
  'the job calls the generator for recent days'
);

select is(
  (select count(*)::int from cron.job where jobname in ('generate-recent-chores', 'generate-todays-chores')),
  1,
  'the job is scheduled once'
);

insert into public.chore_schedules
  (id, pet_id, chore_type, frequency, times_of_day, is_active, created_by, created_at)
values
  ('50000000-0000-0000-0000-000000000008', 'd0000000-0000-0000-0000-000000000001', 'clean_litter_box', 'daily', array['08:00', '08:00']::time[], true, 'a0000000-0000-0000-0000-000000000001', '2026-01-01');

select public.generate_chores_for_date('2027-08-01');

select is(pg_temp.chores_for('50000000-0000-0000-0000-000000000008'), 1, 'a time listed twice creates one chore');

select * from finish();

rollback;
