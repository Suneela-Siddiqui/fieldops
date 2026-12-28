-- PRACFIELD-77. Uses the demo data.
begin;
create extension if not exists pgtap with schema extensions;
select plan(9);

create function pg_temp.act_as(p_user text) returns void language sql as $$
  select set_config('request.jwt.claims',
    json_build_object('sub', 'a0000000-0000-4000-8000-00000000000' || p_user, 'role', 'authenticated')::text, true);
$$;

select hasnt_function('public', 'resolve_job', 'a job cannot be closed in one tap');
select hasnt_function('public', 'hold_for_parts', 'nor put on hold without saying why');

-- J. Okafor finishes SR-4818, which is assigned to them.
select pg_temp.act_as('3');
set local role authenticated;
select public.start_job('SR-4818');

select throws_ok($$select public.close_visit('SR-4818', 'not_a_fault', ' ', 'Ade Mensah')$$,
  'P0001', 'Describe what was done.', 'a summary is required');
select throws_ok($$select public.close_visit('SR-4818', 'not_a_fault', 'Valve was shut', ' ')$$,
  'P0001', 'Add the customer''s name.', 'so is the customer''s name');
select is((select work_summary from public.close_visit('SR-4818', 'needs_parts', 'Vessel on order')),
  'Vessel on order', 'a parts hold keeps its summary');
select public.start_job('SR-4818');
select is((select work_summary from public.close_visit('SR-4818', 'not_a_fault', 'Valve was shut', 'Ade Mensah')),
  'Valve was shut', 'the latest visit replaces it');
select is((select signed_off_by from public.service_requests where id = 'SR-4818'), 'Ade Mensah', 'with who signed it off');

select pg_temp.act_as('1');
select is((select work_summary from public.reopen_request('SR-4818', 'Dropping again')), null, 'reopening clears it');
select ok(exists(select 1 from public.activity where request_id = 'SR-4818' and body like 'Valve was shut%'),
  'and the timeline still has it');

select * from finish();
rollback;
