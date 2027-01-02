alter table public.chores add column scheduled_for timestamptz;

update public.chores set scheduled_for = due_at where schedule_id is not null;

alter table public.chores
  drop constraint chores_schedule_id_due_at_key,
  add constraint chores_schedule_id_scheduled_for_key unique (schedule_id, scheduled_for),
  add constraint chores_scheduled_chore_has_scheduled_for check (
    schedule_id is null or scheduled_for is not null
  );

create table public.chore_schedule_generations (
  schedule_id uuid not null references public.chore_schedules (id) on delete cascade,
  generated_for date not null,
  primary key (schedule_id, generated_for)
);

alter table public.chore_schedule_generations enable row level security;

revoke all on public.chore_schedule_generations from anon, authenticated;

revoke truncate, trigger, references, maintain on public.chore_schedule_generations from service_role;

create function public.family_time_zone()
returns text
language sql
immutable
set search_path = ''
as $$
  select 'America/Los_Angeles';
$$;

create function public.family_date(instant timestamptz)
returns date
language sql
stable
set search_path = ''
as $$
  select (instant at time zone public.family_time_zone())::date;
$$;

create function public.chore_catch_up_days()
returns integer
language sql
immutable
set search_path = ''
as $$
  select 7;
$$;

create function public.generate_chores_for_date(target date)
returns integer
language plpgsql
set search_path = ''
as $$
declare
  created_count integer;
begin
  with claimed as (
    insert into public.chore_schedule_generations (schedule_id, generated_for)
    select s.id, target
    from public.chore_schedules s
    where s.is_active
      and (
        s.frequency = 'daily'
        or (s.frequency = 'weekly' and extract(dow from target)::smallint = any (s.days_of_week))
        or (s.frequency = 'monthly' and extract(day from target)::smallint = s.day_of_month)
      )
    on conflict (schedule_id, generated_for) do nothing
    returning schedule_id
  ),
  slots as (
    select
      s.id,
      s.pet_id,
      s.chore_type,
      s.created_by,
      s.assigned_to,
      s.notes,
      s.created_at,
      (target + t.time_of_day) at time zone public.family_time_zone() as slot
    from public.chore_schedules s
    join claimed c on c.schedule_id = s.id
    cross join lateral (select distinct unnest(s.times_of_day) as time_of_day) t
  ),
  inserted as (
    insert into public.chores (pet_id, schedule_id, chore_type, created_by, assigned_to, notes, due_at, scheduled_for)
    select pet_id, id, chore_type, created_by, assigned_to, notes, slot, slot
    from slots
    where slot >= created_at
    on conflict (schedule_id, scheduled_for) do nothing
    returning 1
  )
  select count(*)::integer into created_count from inserted;

  return created_count;
end;
$$;

create function public.generate_chores_for_recent_days(today date)
returns integer
language sql
set search_path = ''
as $$
  select coalesce(sum(public.generate_chores_for_date(day::date)), 0)::integer
  from generate_series(today - public.chore_catch_up_days(), today, interval '1 day') day;
$$;

create function public.generate_recent_chores()
returns integer
language sql
set search_path = ''
as $$
  select public.generate_chores_for_recent_days(public.family_date(now()));
$$;

create function public.skip_recent_days_on_resume()
returns trigger
language plpgsql
set search_path = ''
as $$
declare
  today date := public.family_date(now());
begin
  insert into public.chore_schedule_generations (schedule_id, generated_for)
  select new.id, day::date
  from generate_series(today - public.chore_catch_up_days(), today, interval '1 day') day
  on conflict (schedule_id, generated_for) do nothing;

  return null;
end;
$$;

create function public.skip_past_days_on_edit()
returns trigger
language plpgsql
set search_path = ''
as $$
declare
  today date := public.family_date(now());
begin
  insert into public.chore_schedule_generations (schedule_id, generated_for)
  select new.id, day::date
  from generate_series(today - public.chore_catch_up_days(), today - 1, interval '1 day') day
  on conflict (schedule_id, generated_for) do nothing;

  return null;
end;
$$;

create trigger chore_schedules_skip_past_days_on_edit
  after update of frequency, times_of_day, days_of_week, day_of_month on public.chore_schedules
  for each row
  when (
    old.frequency is distinct from new.frequency
    or old.times_of_day is distinct from new.times_of_day
    or old.days_of_week is distinct from new.days_of_week
    or old.day_of_month is distinct from new.day_of_month
  )
  execute function public.skip_past_days_on_edit();

insert into public.chore_schedule_generations (schedule_id, generated_for)
select s.id, day::date
from public.chore_schedules s
cross join generate_series(
  public.family_date(now()) - public.chore_catch_up_days(),
  public.family_date(now()) - 1,
  interval '1 day'
) day;

create trigger chore_schedules_skip_recent_days_on_resume
  after update of is_active on public.chore_schedules
  for each row
  when (not old.is_active and new.is_active)
  execute function public.skip_recent_days_on_resume();

revoke execute on function
  public.family_time_zone(),
  public.family_date(timestamptz),
  public.chore_catch_up_days(),
  public.generate_chores_for_date(date),
  public.generate_chores_for_recent_days(date),
  public.generate_recent_chores(),
  public.skip_recent_days_on_resume(),
  public.skip_past_days_on_edit()
from public, anon, authenticated, service_role;

grant execute on function
  public.family_time_zone(),
  public.family_date(timestamptz),
  public.chore_catch_up_days(),
  public.generate_chores_for_date(date),
  public.generate_chores_for_recent_days(date),
  public.generate_recent_chores()
to service_role;

select cron.schedule('generate-recent-chores', '5 * * * *', 'select public.generate_recent_chores()');
