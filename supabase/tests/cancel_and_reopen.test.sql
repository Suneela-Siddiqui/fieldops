-- PRACFIELD-76. Uses the demo data: SR-4821 is new, SR-4807 on parts hold and
-- SR-4796 resolved, all Meridian's.
begin;
create extension if not exists pgtap with schema extensions;
select plan(19);

create function pg_temp.act_as(p_user text) returns void language sql as $$
  select set_config('request.jwt.claims',
    json_build_object('sub', 'a0000000-0000-4000-8000-00000000000' || p_user, 'role', 'authenticated')::text, true);
$$;
update public.service_requests set resolved_at = now() where id = 'SR-4796';
set local role authenticated;

select pg_temp.act_as('3');
select throws_ok($$select public.cancel_request('SR-4807', 'No')$$, '42501', null, 'technicians cannot cancel');
select throws_ok($$select public.reopen_request('SR-4796', 'No')$$, '42501', null, 'technicians cannot reopen');

-- Customer (Priya Raman)
select pg_temp.act_as('2');
select throws_ok($$select public.cancel_request('SR-4821', '')$$, 'P0001', null, 'cancelling needs a reason');
select throws_ok($$select public.cancel_request('SR-4802', 'x')$$, 'P0002', null, 'customers cannot cancel another company''s request');
select throws_ok($$select public.cancel_request('SR-4807', 'x')$$, 'P0001', null, 'customers cannot cancel once work started');
select is((select status::text from public.cancel_request('SR-4821', 'It works again')), 'cancelled',
  'customers can cancel before anyone is assigned');
select is((select body from public.activity where request_id = 'SR-4821' order by id desc limit 1), 'It works again',
  'the reason is on the timeline');
select throws_ok($$select public.add_note('SR-4821', 'Hello')$$, 'P0001', null, 'cancelled requests are read-only');
select throws_ok($$select public.reopen_request('SR-4821', 'x')$$, 'P0001', null, 'cancelled requests are not reopened');
select ok(not private.can_upload_photo('SR-4821/a.png'), 'cancelled requests take no photos');

select throws_ok($$select public.reopen_request('SR-4796', ' ')$$, 'P0001', null, 'reopening needs a reason');
select lives_ok($$select public.reopen_request('SR-4796', 'Leaking again')$$, 'customers can reopen a recent repair');
select results_eq(
  $$select status::text, technician_id is null, started_at is null, resolved_at is null, sla_due > now()
    from public.service_requests where id = 'SR-4796'$$,
  $$values ('new', true, true, true, true)$$, 'it goes back to dispatch as a new visit');
select is((select count(*) from public.request_checks where request_id = 'SR-4796'), 0::bigint, 'the checklist starts again');

reset role;
select lives_ok($$select private.raise_invoice(r) from public.service_requests r where r.id = 'SR-4796'$$,
  'finishing it again does not fail');
select is((select count(*) from public.invoices where request_id = 'SR-4796'), 1::bigint, 'and it is not billed twice');
update public.service_requests set resolved_at = now() - interval '31 days' where id = 'SR-4802';
set local role authenticated;

select set_config('request.jwt.claims',
  json_build_object('sub', (select id from public.profiles where false), 'role', 'authenticated')::text, true);
select throws_ok($$select public.cancel_request('SR-4807', 'x')$$, '42501', null, 'strangers cannot cancel');

-- Dispatcher
select pg_temp.act_as('1');
select is((select status::text from public.cancel_request('SR-4807', 'Unit being replaced')), 'cancelled',
  'dispatch can cancel after work started');
select is((select status::text from public.reopen_request('SR-4802', 'Customer called')), 'new',
  'dispatch can reopen an old repair');

select * from finish();
rollback;
