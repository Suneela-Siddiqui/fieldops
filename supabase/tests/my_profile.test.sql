-- PRACFIELD-79. Uses the demo data.
begin;
create extension if not exists pgtap with schema extensions;
select plan(8);

create function pg_temp.act_as(p_user text) returns void language sql as $$
  select set_config('request.jwt.claims',
    json_build_object('sub', 'a0000000-0000-4000-8000-00000000000' || p_user, 'role', 'authenticated')::text, true);
$$;

set local role anon;
select throws_ok($$select public.update_my_profile('X')$$, '42501', null, 'visitors have no profile');
set local role authenticated;

select pg_temp.act_as('2');
select throws_ok($$select public.update_my_profile(' ')$$, 'P0001', 'Enter your name.', 'a name is required');
select public.update_my_profile(' Priya  Shah ', ' 123 ');
select is((select full_name || '/' || phone from public.profiles where id = auth.uid()), 'Priya Shah/123', 'the profile is saved');
select is((select name || '/' || phone from public.contacts where profile_id = auth.uid()), 'Priya Shah/123',
  'and so is the contact card');

select pg_temp.act_as('3');
select public.update_my_profile('Joseph Obi', '456');
select is((select short_name || '/' || phone from public.technicians where profile_id = auth.uid()), 'J. Obi/456',
  'customers see the engineer''s new name');

select pg_temp.act_as('1');
select lives_ok($$select public.update_my_profile('Dana', '789')$$, 'dispatch has a profile too');
select is((select count(*)::int from public.technicians where phone = '789'), 0, 'nobody else''s details change');
select is((select count(*)::int from public.contacts where phone in ('789', '456')), 0, 'nor any contact''s');

select * from finish();
rollback;
