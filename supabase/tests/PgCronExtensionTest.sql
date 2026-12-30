begin;

create extension if not exists pgtap with schema extensions;

select plan(6);

select has_extension('pg_cron', 'pg_cron extension is installed');
select has_schema('cron', 'cron schema exists');
select has_table('cron', 'job', 'cron.job table exists');
select ok(has_table_privilege('postgres', 'cron.job', 'select'), 'postgres can read scheduled jobs');
select ok(not has_schema_privilege('anon', 'cron', 'usage'), 'anon cannot use the cron schema');
select ok(not has_schema_privilege('authenticated', 'cron', 'usage'), 'authenticated users cannot use the cron schema');

select * from finish();

rollback;
