begin;

create extension if not exists pgtap with schema extensions;

select plan(40);

select enum_has_labels('public', 'user_type', array['admin', 'user'], 'user_type has admin and user');
select enum_has_labels('public', 'pet_type', array['dog', 'cat'], 'pet_type has dog and cat');
select enum_has_labels('public', 'pet_status', array['at_home', 'outside'], 'pet_status has at_home and outside');
select enum_has_labels(
  'public',
  'chore_type',
  array['feed', 'walk', 'bathe', 'medicine', 'wash_food_bowls', 'clean_litter_box', 'brush', 'greenie'],
  'chore_type has every chore'
);
select enum_has_labels('public', 'chore_frequency', array['daily', 'weekly', 'monthly'], 'chore_frequency has daily, weekly and monthly');

select columns_are(
  'public',
  'profiles',
  array['id', 'first_name', 'last_name', 'avatar_path', 'user_type', 'created_at'],
  'profiles has the expected columns'
);
select columns_are(
  'public',
  'pets',
  array['id', 'name', 'pet_type', 'status', 'status_updated_at', 'status_updated_by', 'created_at'],
  'pets has the expected columns'
);
select columns_are(
  'public',
  'chore_schedules',
  array[
    'id', 'pet_id', 'chore_type', 'frequency', 'times_of_day', 'days_of_week', 'day_of_month',
    'assigned_to', 'notes', 'is_active', 'created_by', 'created_at'
  ],
  'chore_schedules has the expected columns'
);
select columns_are(
  'public',
  'chores',
  array[
    'id', 'pet_id', 'schedule_id', 'chore_type', 'created_by', 'assigned_to', 'due_at',
    'completed_at', 'completed_by', 'notes', 'created_at', 'scheduled_for'
  ],
  'chores has the expected columns'
);
select columns_are(
  'public',
  'posts',
  array['id', 'user_id', 'pet_id', 'photo_path', 'caption', 'created_at'],
  'posts has the expected columns'
);

select col_is_pk('public', 'profiles', 'id', 'profiles.id is the primary key');
select fk_ok('public', 'profiles', 'id', 'auth', 'users', 'id', 'profiles.id references auth.users');
select col_default_is('public', 'profiles', 'user_type', 'user'::public.user_type, 'new profiles are users by default');

select col_default_is('public', 'pets', 'status', 'at_home'::public.pet_status, 'new pets are at home by default');
select fk_ok('public', 'pets', 'status_updated_by', 'public', 'profiles', 'id', 'pets.status_updated_by references profiles');

select col_type_is('public', 'chore_schedules', 'times_of_day', 'time without time zone[]', 'times_of_day is a time array');
select col_type_is('public', 'chore_schedules', 'days_of_week', 'smallint[]', 'days_of_week is a smallint array');
select col_type_is('public', 'chore_schedules', 'day_of_month', 'smallint', 'day_of_month is a smallint');
select col_is_null('public', 'chore_schedules', 'assigned_to', 'chore_schedules.assigned_to is optional');
select col_default_is('public', 'chore_schedules', 'is_active', 'true', 'new schedules are active');
select fk_ok('public', 'chore_schedules', 'pet_id', 'public', 'pets', 'id', 'chore_schedules.pet_id references pets');

select fk_ok('public', 'chores', 'pet_id', 'public', 'pets', 'id', 'chores.pet_id references pets');
select fk_ok(
  'public', 'chores', array['schedule_id', 'pet_id', 'chore_type'],
  'public', 'chore_schedules', array['id', 'pet_id', 'chore_type'],
  'a chore''s schedule, pet and chore type reference one schedule'
);
select fk_ok('public', 'chores', 'completed_by', 'public', 'profiles', 'id', 'chores.completed_by references profiles');
select col_is_null('public', 'chores', 'completed_at', 'chores.completed_at is optional');
select col_not_null('public', 'chores', 'due_at', 'chores.due_at is required');
select col_is_unique('public', 'chores', array['schedule_id', 'scheduled_for'], 'chores are unique per schedule and scheduled time');

select fk_ok('public', 'posts', 'user_id', 'public', 'profiles', 'id', 'posts.user_id references profiles');
select fk_ok('public', 'posts', 'pet_id', 'public', 'pets', 'id', 'posts.pet_id references pets');
select col_not_null('public', 'posts', 'photo_path', 'posts.photo_path is required');

select has_index('public', 'chores', 'chores_pet_id_due_at_idx', array['pet_id', 'due_at'], 'chores are indexed by pet and due time');
select has_index(
  'public', 'chores', 'chores_assigned_to_due_at_idx', array['assigned_to', 'due_at'],
  'chores are indexed by assignee and due time'
);
select has_index('public', 'posts', 'posts_pet_id_created_at_idx', array['pet_id', 'created_at'], 'posts are indexed by pet and date');
select is(
  (select pg_get_indexdef('public.posts_pet_id_created_at_idx'::regclass) like '%created_at DESC%'),
  true,
  'posts index sorts newest first'
);

select ok((select relrowsecurity from pg_class where oid = 'public.profiles'::regclass), 'RLS is enabled on profiles');
select ok((select relrowsecurity from pg_class where oid = 'public.pets'::regclass), 'RLS is enabled on pets');
select ok((select relrowsecurity from pg_class where oid = 'public.chore_schedules'::regclass), 'RLS is enabled on chore_schedules');
select ok((select relrowsecurity from pg_class where oid = 'public.chores'::regclass), 'RLS is enabled on chores');
select ok((select relrowsecurity from pg_class where oid = 'public.posts'::regclass), 'RLS is enabled on posts');

select is(
  (select count(*)::int from pg_policies where schemaname = 'public'),
  0,
  'no policies exist yet, so clients are denied by default'
);

select * from finish();

rollback;
