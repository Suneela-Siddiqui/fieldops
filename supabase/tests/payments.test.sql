-- PRACFIELD-75: paying an invoice. Uses the demo data: INV-4796 is Meridian's.
begin;
create extension if not exists pgtap with schema extensions;
select plan(20);

select set_config('test.invoice', (select id::text from public.invoices where request_id = 'SR-4796'), true);
select set_config('test.other', (select id::text from public.invoices where request_id = 'SR-4802'), true);
create function pg_temp.act_as(p_user text) returns void language sql as $$
  select set_config('request.jwt.claims',
    json_build_object('sub', 'a0000000-0000-4000-8000-00000000000' || p_user, 'role', 'authenticated')::text, true);
$$;
set local role authenticated;

-- Customer (Priya Raman)
select pg_temp.act_as('2');
select is((select account_name from public.payment_details), 'FieldOps Demo Ltd', 'customers see where to pay');
select throws_ok($$select public.set_payment_details('Me', '', '123')$$, '42501', null, 'customers cannot change where money goes');
select throws_ok($$select public.confirm_payment(current_setting('test.invoice')::uuid)$$, '42501', null,
  'customers cannot mark an invoice paid');
select throws_ok($$select public.report_payment(current_setting('test.other')::uuid, 'X')$$, 'P0002', null,
  'customers cannot touch another company''s invoice');
select throws_ok($$select public.report_payment(current_setting('test.invoice')::uuid, ' ')$$, 'P0001', null,
  'a transfer needs its reference');
select lives_ok($$select public.report_payment(current_setting('test.invoice')::uuid, 'INV-4796')$$, 'customer reports a transfer');
select ok((select paid_at is null and payment_reported_at is not null from public.invoices
  where id = current_setting('test.invoice')::uuid), 'reporting does not mark it paid');
select throws_ok($$select public.report_payment(current_setting('test.invoice')::uuid, 'again')$$, 'P0001', null,
  'a transfer is reported once');

-- Technician
select pg_temp.act_as('3');
select is((select count(*) from public.payment_details), 0::bigint, 'technicians do not see bank details');
select throws_ok($$select public.confirm_payment(current_setting('test.invoice')::uuid)$$, '42501', null,
  'technicians cannot confirm payments');

-- Dispatcher
select pg_temp.act_as('1');
select throws_ok($$select public.reject_payment(current_setting('test.invoice')::uuid, '')$$, 'P0001', null, 'sending back needs a reason');
select lives_ok($$select public.reject_payment(current_setting('test.invoice')::uuid, 'Not in our account yet')$$, 'dispatch sends it back');
select results_eq(
  $$select payment_reported_at is null, payment_problem from public.invoices where id = current_setting('test.invoice')::uuid$$,
  $$values (true, 'Not in our account yet')$$, 'it is due again, with the reason');
select throws_ok($$select public.reject_payment(current_setting('test.invoice')::uuid, 'Again')$$, 'P0001', null, 'nothing left to send back');

select pg_temp.act_as('2');
select lives_ok($$select public.report_payment(current_setting('test.invoice')::uuid, 'INV-4796 B')$$, 'customer tries again');
select pg_temp.act_as('1');
select lives_ok($$select public.confirm_payment(current_setting('test.invoice')::uuid)$$, 'dispatch confirms');
select results_eq(
  $$select paid_at is not null, payment_reference, payment_problem from public.invoices where id = current_setting('test.invoice')::uuid$$,
  $$values (true, 'INV-4796 B', '')$$, 'it is paid and keeps its reference');
select throws_ok($$select public.confirm_payment(current_setting('test.invoice')::uuid)$$, 'P0001', null, 'an invoice is paid once');
select lives_ok($$select public.set_payment_details('New Name', 'New Bank', '999')$$, 'dispatch changes the bank details');

-- Signed out
reset role;
set local role anon;
select throws_ok($$select * from public.payment_details$$, '42501', null, 'signed-out visitors see no bank details');

select * from finish();
rollback;
