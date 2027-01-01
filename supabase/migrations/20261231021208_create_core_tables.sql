create type public.user_type as enum ('admin', 'user');

create type public.pet_type as enum ('dog', 'cat');

create type public.pet_status as enum ('at_home', 'outside');

create type public.chore_type as enum (
  'feed',
  'walk',
  'bathe',
  'medicine',
  'wash_food_bowls',
  'clean_litter_box',
  'brush',
  'greenie'
);

create type public.chore_frequency as enum ('daily', 'weekly', 'monthly');

create table public.profiles (
  id uuid primary key references auth.users (id) on delete cascade,
  first_name text not null,
  last_name text not null,
  avatar_path text,
  user_type public.user_type not null default 'user',
  created_at timestamptz not null default now(),
  constraint profiles_first_name_not_blank check (first_name ~ '\S'),
  constraint profiles_last_name_not_blank check (last_name ~ '\S')
);

create table public.pets (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  pet_type public.pet_type not null,
  status public.pet_status not null default 'at_home',
  status_updated_at timestamptz,
  status_updated_by uuid references public.profiles (id) on delete set null,
  created_at timestamptz not null default now(),
  constraint pets_name_not_blank check (name ~ '\S')
);

create table public.chore_schedules (
  id uuid primary key default gen_random_uuid(),
  pet_id uuid not null references public.pets (id) on delete cascade,
  chore_type public.chore_type not null,
  frequency public.chore_frequency not null,
  times_of_day time[] not null,
  days_of_week smallint[],
  day_of_month smallint,
  assigned_to uuid references public.profiles (id) on delete set null,
  notes text,
  is_active boolean not null default true,
  created_by uuid references public.profiles (id) on delete set null,
  created_at timestamptz not null default now(),
  constraint chore_schedules_id_pet_id_chore_type_key unique (id, pet_id, chore_type),
  constraint chore_schedules_times_of_day_valid check (
    cardinality(times_of_day) > 0
    and array_ndims(times_of_day) = 1
    and array_position(times_of_day, null) is null
    and '24:00'::time <> all (times_of_day)
  ),
  constraint chore_schedules_daily_shape check (
    frequency <> 'daily'
    or (days_of_week is null and day_of_month is null)
  ),
  constraint chore_schedules_weekly_shape check (
    frequency <> 'weekly'
    or (
      days_of_week is not null
      and cardinality(days_of_week) > 0
      and array_ndims(days_of_week) = 1
      and array_position(days_of_week, null) is null
      and days_of_week <@ array[0, 1, 2, 3, 4, 5, 6]::smallint[]
      and day_of_month is null
    )
  ),
  constraint chore_schedules_monthly_shape check (
    frequency <> 'monthly'
    or (
      day_of_month is not null
      and day_of_month between 1 and 31
      and days_of_week is null
    )
  )
);

create table public.chores (
  id uuid primary key default gen_random_uuid(),
  pet_id uuid not null references public.pets (id) on delete cascade,
  schedule_id uuid,
  chore_type public.chore_type not null,
  created_by uuid references public.profiles (id) on delete set null,
  assigned_to uuid references public.profiles (id) on delete set null,
  due_at timestamptz not null,
  completed_at timestamptz,
  completed_by uuid references public.profiles (id) on delete set null,
  notes text,
  created_at timestamptz not null default now(),
  constraint chores_schedule_fkey foreign key (schedule_id, pet_id, chore_type)
    references public.chore_schedules (id, pet_id, chore_type)
    on update cascade
    on delete set null (schedule_id),
  constraint chores_schedule_id_due_at_key unique (schedule_id, due_at),
  constraint chores_completed_by_requires_completed_at check (
    completed_by is null or completed_at is not null
  )
);

create table public.posts (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles (id) on delete cascade,
  pet_id uuid not null references public.pets (id) on delete cascade,
  photo_path text not null unique,
  caption text,
  created_at timestamptz not null default now(),
  constraint posts_caption_max_length check (char_length(caption) <= 500)
);

create index chores_pet_id_due_at_idx on public.chores (pet_id, due_at);

create index chores_assigned_to_due_at_idx on public.chores (assigned_to, due_at);

create index posts_pet_id_created_at_idx on public.posts (pet_id, created_at desc);

alter table public.profiles enable row level security;

alter table public.pets enable row level security;

alter table public.chore_schedules enable row level security;

alter table public.chores enable row level security;

alter table public.posts enable row level security;

revoke all on public.profiles, public.pets, public.chore_schedules, public.chores, public.posts from anon;

revoke truncate, trigger, references, maintain
  on public.profiles, public.pets, public.chore_schedules, public.chores, public.posts
  from authenticated;

alter default privileges for role postgres in schema public revoke all on tables from anon;

alter default privileges for role postgres in schema public
  revoke truncate, trigger, references, maintain on tables from authenticated;

alter default privileges for role postgres in schema public revoke all on sequences from anon;

alter default privileges for role postgres revoke execute on functions from public;

alter default privileges for role postgres in schema public revoke execute on functions from anon;
