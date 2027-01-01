begin;

create extension if not exists pgtap with schema extensions;

select plan(13);

select results_eq(
  $$ select id, public, file_size_limit, allowed_mime_types from storage.buckets where id in ('avatars', 'pet-photos') order by id $$,
  $$ values
    ('avatars'::text, false, 4194304::bigint, array['image/jpeg']::text[]),
    ('pet-photos'::text, false, 4194304::bigint, array['image/jpeg']::text[]) $$,
  'avatars and pet-photos are private, JPEG only, up to 4 MB'
);

select is(
  (select count(*)::int from pg_policies where schemaname = 'storage'),
  0,
  'storage has no policies, so only the server role can reach files'
);

select ok(
  (select relrowsecurity from pg_class where oid = 'storage.objects'::regclass)
    and (select relrowsecurity from pg_class where oid = 'storage.buckets'::regclass),
  'row level security is on for storage objects and buckets'
);

set local role service_role;

insert into storage.objects (bucket_id, name) values ('avatars', 'probe-owner.jpg');

reset role;

set local role anon;

select is((select count(*)::int from storage.objects where name = 'probe-owner.jpg'), 0, 'anon cannot list stored files');

select is((select count(*)::int from storage.buckets), 0, 'anon cannot list buckets');

select throws_ok(
  $$ insert into storage.objects (bucket_id, name) values ('avatars', 'anon.jpg') $$,
  '42501',
  null,
  'anon cannot store a file'
);

reset role;

set local role authenticated;

select is((select count(*)::int from storage.objects where name = 'probe-owner.jpg'), 0, 'signed-in users cannot list stored files');

select is((select count(*)::int from storage.buckets), 0, 'signed-in users cannot list buckets');

select throws_ok(
  $$ insert into storage.buckets (id, name, public) values ('sneaky', 'sneaky', true) $$,
  '42501',
  null,
  'signed-in users cannot create a bucket'
);

select throws_ok(
  $$ insert into storage.objects (bucket_id, name) values ('pet-photos', 'user/post.jpg') $$,
  '42501',
  null,
  'signed-in users cannot store a file'
);

update storage.objects set name = 'stolen.jpg' where name = 'probe-owner.jpg';

update storage.buckets set public = true;

reset role;

set local role anon;

update storage.buckets set public = true;

select throws_ok(
  $$ insert into storage.buckets (id, name, public) values ('sneaky', 'sneaky', true) $$,
  '42501',
  null,
  'anon cannot create a bucket'
);

reset role;

set local role service_role;

select is(
  (select count(*)::int from storage.objects where bucket_id = 'avatars' and name = 'probe-owner.jpg'),
  1,
  'signed-in users could not rename a stored file'
);

select is(
  (select count(*)::int from storage.buckets where id in ('avatars', 'pet-photos') and public),
  0,
  'anon and signed-in users could not make a bucket public'
);

reset role;

select * from finish();

rollback;
