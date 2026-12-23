-- PRACFIELD-68 and 69: a request from first report to paid invoice.
begin;
create extension if not exists pgtap with schema extensions;
select plan(37);

-- Priya reports a fault
set local role authenticated;
select set_config('request.jwt.claims', '{"sub": "a0000000-0000-4000-8000-000000000002", "role": "authenticated"}', true);
select lives_ok(
  $$select public.create_request('plumbing', 'Tap dripping. Getting worse.', 'Meridian House', 'high', null, 'Kitchen tap')$$,
  'customer creates a request');
select set_config('test.id', (select id from public.service_requests order by created_at desc limit 1), true);
select ok(current_setting('test.id') ~ '^SR-\d+$' and current_setting('test.id') > 'SR-4821', 'numbers continue after the demo data');
select results_eq(
  $$select title, status::text, sla_due - created_at from public.service_requests where id = current_setting('test.id')$$,
  $$values ('Tap dripping', 'new', interval '8 hours')$$, 'title and SLA are set from the report');
select is((select count(*) from public.activity where request_id = current_setting('test.id')), 1::bigint, 'timeline starts');
select throws_ok(
  $$select public.create_request('hvac', 'x', 'x', 'low', (select id from public.equipment where tag = 'FRZ-02'))$$,
  null, null, 'customer cannot use another customer''s equipment');
select throws_ok(
  $$select public.assign_technician(current_setting('test.id'), gen_random_uuid())$$, '42501', null, 'customer cannot assign');

-- Photos
select lives_ok(
  $$insert into storage.objects (bucket_id, name, owner_id)
    values ('request-photos', current_setting('test.id') || '/tap.jpg', 'a0000000-0000-4000-8000-000000000002')$$,
  'customer uploads a photo to their request');
select throws_ok(
  $$insert into storage.objects (bucket_id, name, owner_id)
    values ('request-photos', 'SR-4820/x.jpg', 'a0000000-0000-4000-8000-000000000002')$$,
  '42501', null, 'customer cannot upload to another customer''s request');
select throws_ok(
  $$insert into storage.objects (bucket_id, name, owner_id)
    values ('request-photos', 'SR-4796/x.jpg', 'a0000000-0000-4000-8000-000000000002')$$,
  '42501', null, 'resolved requests take no photos');
select lives_ok(
  $$select public.add_attachment(current_setting('test.id'), current_setting('test.id') || '/tap.jpg', 'tap.jpg')$$,
  'the photo is listed on the request');
select throws_ok(
  $$select public.add_attachment(current_setting('test.id'), current_setting('test.id') || '/missing.jpg', 'x.jpg')$$,
  'P0001', 'Upload the photo first.', 'a photo must be uploaded first');

-- Dispatch
select set_config('request.jwt.claims', '{"sub": "a0000000-0000-4000-8000-000000000001", "role": "authenticated"}', true);
select throws_ok(
  $$select public.schedule_visit(current_setting('test.id'), now())$$, 'P0001', 'Assign a technician first.', 'no visit before a technician');
select lives_ok(
  $$select public.assign_technician(current_setting('test.id'), (select id from public.technicians where engineer_id = 'ENG-2214'))$$,
  'dispatcher assigns');
select is((select status::text from public.service_requests where id = current_setting('test.id')), 'assigned', 'status is assigned');
select lives_ok($$select public.schedule_visit(current_setting('test.id'), now() + interval '1 day')$$, 'dispatcher schedules');
select lives_ok($$select public.set_priority(current_setting('test.id'), 'urgent')$$, 'dispatcher raises priority');
select is(
  (select title from public.activity where request_id = current_setting('test.id') order by id desc limit 1),
  'Priority raised to Urgent', 'priority change is on the timeline');
select throws_ok($$select public.start_job(current_setting('test.id'))$$, '42501', null, 'dispatcher cannot start a job');

-- Joseph does the work
select set_config('request.jwt.claims', '{"sub": "a0000000-0000-4000-8000-000000000003", "role": "authenticated"}', true);
select throws_ok(
  $$select public.resolve_job(current_setting('test.id'))$$, 'P0001', 'Start the job first.', 'cannot resolve before starting');
select lives_ok($$select public.start_job(current_setting('test.id'))$$, 'technician starts');
select isnt((select started_at from public.service_requests where id = current_setting('test.id')), null, 'start time recorded');
select lives_ok($$select public.save_diagnosis(current_setting('test.id'), 'Worn washer')$$, 'diagnosis saved');
select lives_ok($$select public.add_part(current_setting('test.id'), 'Drain hose 2 m', 1)$$, 'part added');
select lives_ok($$select public.add_part(current_setting('test.id'), 'drain hose 2 M', 2)$$, 'same part added again');
select results_eq(
  $$select name, quantity from public.request_parts where request_id = current_setting('test.id')$$,
  $$values ('Drain hose 2 m', 3)$$, 'quantities add up');
select throws_ok(
  $$select public.close_visit(current_setting('test.id'), 'fixed', 'Replaced washer', 'Priya Raman')$$,
  'P0001', 'Finish the required checklist items first.', 'a fix needs the checklist');
select throws_ok(
  $$select public.set_check(current_setting('test.id'), (select id from public.checklist_items where category = 'hvac' limit 1), true)$$,
  'P0002', null, 'checklist items must match the job');
select lives_ok(
  $$select public.set_check(current_setting('test.id'), id, true) from public.checklist_items where category = 'plumbing' and required$$,
  'required items ticked');
select throws_ok(
  $$select public.close_visit(current_setting('test.id'), 'fixed', 'Replaced washer')$$,
  'P0001', 'Add the customer''s name.', 'a fix needs a sign-off');
select lives_ok(
  $$select public.close_visit(current_setting('test.id'), 'fixed', 'Replaced washer', 'Priya Raman')$$, 'visit closed');
select throws_ok(
  $$select public.add_part(current_setting('test.id'), 'Washer', 1)$$, 'P0001', null, 'resolved jobs are read-only');
select lives_ok($$select public.start_job('SR-4807')$$, 'a job on parts hold can be resumed');
select is(
  (select status::text from public.close_visit('SR-4807', 'needs_parts', 'Sensor on order')), 'parts_hold',
  'needing parts keeps the job open');

-- Invoice: 45 call-out + 1 h at 85 + 3 hoses at 12.50 = 167.50, plus 20% VAT
select set_config('request.jwt.claims', '{"sub": "a0000000-0000-4000-8000-000000000002", "role": "authenticated"}', true);
select results_eq(
  $$select subtotal, vat, total, paid_at is null from public.invoices where request_id = current_setting('test.id')$$,
  $$values (167.50, 33.50, 201.00, true)$$, 'the invoice adds up');
select lives_ok(
  $$select public.pay_invoice((select id from public.invoices where request_id = current_setting('test.id')))$$, 'customer pays');
select isnt(
  (select paid_at from public.invoices where request_id = current_setting('test.id')), null, 'the invoice is paid');

-- A brand-new customer gets an account with their first request
reset role;
insert into auth.users (instance_id, id, aud, role, email, raw_user_meta_data)
values ('00000000-0000-0000-0000-000000000000', 'a0000000-0000-4000-8000-0000000000ff', 'authenticated', 'authenticated',
  'new@fieldops.example', '{"full_name": "New Person"}');
set local role authenticated;
select set_config('request.jwt.claims', '{"sub": "a0000000-0000-4000-8000-0000000000ff", "role": "authenticated"}', true);
select is(
  (select status::text from public.create_request('hvac', 'No heating', 'Home', 'normal', null, 'Boiler')), 'new',
  'a new customer can report a fault straight away');

select * from finish();
rollback;
