-- PRACFIELD-80. One request from report to payment, checking who is told what.
-- User 1 is dispatch, 2 the customer, 3 the engineer, 4 another customer.
begin;
create extension if not exists pgtap with schema extensions;
select plan(21);

create function pg_temp.act_as(p_user text) returns void language sql as $$
  select set_config('request.jwt.claims',
    json_build_object('sub', 'a0000000-0000-4000-8000-00000000000' || p_user, 'role', 'authenticated')::text, true);
$$;
-- What somebody was told since the last look, oldest first.
create function pg_temp.told(p_user text) returns text language plpgsql as $$
declare v text;
begin
  perform pg_temp.act_as(p_user);
  select coalesce(string_agg(title, ', ' order by id), '') into v from public.notifications where read_at is null;
  perform public.mark_notifications_read();
  return v;
end;
$$;

select is((select count(*)::int from public.notifications), 0, 'the demo data tells nobody');
set local role authenticated;

select pg_temp.act_as('2');
select set_config('test.id', (public.create_request('plumbing', 'Tap drips', 'Floor 1', p_equipment_name => 'Tap')).id, true);
select is(pg_temp.told('1'), 'New request from Meridian Ltd', 'dispatch hears about a new request');
select is(pg_temp.told('2'), '', 'the person who did it does not');

select pg_temp.act_as('1');
select public.assign_technician(current_setting('test.id'), (select id from public.technicians where short_name = 'J. Okafor'));
select public.schedule_visit(current_setting('test.id'), now() + interval '1 day');
select public.schedule_visit(current_setting('test.id'), now() + interval '2 days');
select is(pg_temp.told('3'), 'New job for you, Visit booked, Visit time changed', 'the engineer hears about the job');
select is(pg_temp.told('2'), 'Engineer assigned, Visit booked, Visit time changed', 'so does the customer');
select is((select count(*)::int from public.notifications where visit_at is not null), 2, 'with the visit times');

select pg_temp.act_as('2');
select public.add_note(current_setting('test.id'), 'Ring the bell');
select is(pg_temp.told('1') || '/' || pg_temp.told('3'),
  'New note on ' || current_setting('test.id') || '/New note on ' || current_setting('test.id'), 'notes reach the other sides');

select pg_temp.act_as('3');
select public.start_job(current_setting('test.id'));
select public.close_visit(current_setting('test.id'), 'needs_parts', 'Washer on order');
select is(pg_temp.told('1'), 'Needs parts and a return visit', 'dispatch hears about a return visit');
select is(pg_temp.told('2'), 'Waiting for parts', 'and the customer');
select pg_temp.act_as('3');
select public.start_job(current_setting('test.id'));
select public.close_visit(current_setting('test.id'), 'not_a_fault', 'Tap was open', 'Priya');
select is(pg_temp.told('2'), 'Job done, Invoice ready', 'the customer hears it is done');

select pg_temp.act_as('2');
select public.report_payment((select id from public.invoices where request_id = current_setting('test.id')), 'REF1');
select is(pg_temp.told('1'), 'Payment to confirm', 'dispatch hears about a payment');
select public.reject_payment((select id from public.invoices where request_id = current_setting('test.id')), 'Not there');
select is(pg_temp.told('2'), 'Payment not received', 'the customer hears it bounced');
select public.report_payment((select id from public.invoices where request_id = current_setting('test.id')), 'REF2');
select pg_temp.act_as('1');
select public.confirm_payment((select id from public.invoices where request_id = current_setting('test.id')));
select is(pg_temp.told('2'), 'Payment confirmed', 'and when it arrives');
select ok((select bool_and(about_invoice) from public.notifications where title like 'Payment%'), 'payments open the invoice');

select pg_temp.told('1');
select pg_temp.act_as('2');
select public.reopen_request(current_setting('test.id'), 'Drips again');
select is(pg_temp.told('1'), 'Still not fixed', 'dispatch hears about a reopened repair');
select public.assign_technician(current_setting('test.id'), (select id from public.technicians where short_name = 'J. Okafor'));
select public.assign_technician(current_setting('test.id'), (select id from public.technicians where short_name = 'M. Vella'));
select is(pg_temp.told('3'), 'New job for you, Job given to another engineer', 'an engineer hears when a job moves on');
select pg_temp.told('5');
select pg_temp.act_as('2');
select public.cancel_request(current_setting('test.id'), 'Fixed it myself');
select is(pg_temp.told('5') || '/' || pg_temp.told('1'), 'Job cancelled/Request cancelled', 'everyone hears about a cancellation');

select is(pg_temp.told('4'), '', 'other companies hear nothing');
select is_empty($$select 1 from public.notifications$$, 'and cannot read anyone else''s');
select throws_ok($$update public.notifications set title = 'x'$$, '42501', null, 'nobody edits them directly');
select pg_temp.act_as('2');
reset role;
set local role anon;
select throws_ok($$select public.mark_notifications_read()$$, '42501', null, 'visitors have none');

select * from finish();
rollback;
