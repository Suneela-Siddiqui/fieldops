-- PRACFIELD-67: each role sees only its own data. Runs on the demo data.
begin;
create extension if not exists pgtap with schema extensions;
select plan(31);

-- Signed out
set local role anon;
select throws_ok('select * from public.service_requests', '42501', null, 'signed out: no requests');
select throws_ok('select * from public.profiles', '42501', null, 'signed out: no profiles');
select throws_ok($$select public.start_job('SR-4818')$$, '42501', null, 'signed out: no actions');

-- Dispatcher
set local role authenticated;
select set_config('request.jwt.claims', '{"sub": "a0000000-0000-4000-8000-000000000001", "role": "authenticated"}', true);
select is((select count(*) from public.service_requests), 8::bigint, 'dispatcher sees every request');
select is((select count(*) from public.customers), 5::bigint, 'dispatcher sees every customer');
select is((select count(*) from public.technicians), 3::bigint, 'dispatcher sees the roster');
select is((select count(*) from public.invoices), 2::bigint, 'dispatcher sees every invoice');

-- Customer (Priya, Meridian Ltd)
select set_config('request.jwt.claims', '{"sub": "a0000000-0000-4000-8000-000000000002", "role": "authenticated"}', true);
select set_eq('select id from public.service_requests', array['SR-4821', 'SR-4807', 'SR-4796'], 'customer sees own requests');
select set_eq('select name from public.customers', array['Meridian Ltd'], 'customer sees own account');
select is((select count(*) from public.equipment), 3::bigint, 'customer sees own equipment');
select set_eq('select short_name from public.technicians', array['J. Okafor'], 'customer sees only their engineer');
select set_eq('select number from public.invoices', array['INV-4796'], 'customer sees own invoices');
select is((select count(*) from public.invoice_lines), 4::bigint, 'customer sees own invoice lines');
select is((select count(*) from public.activity where request_id = 'SR-4820'), 0::bigint, 'customer: no timeline of others');
select is((select count(*) from public.attachments where request_id = 'SR-4820'), 0::bigint, 'customer: no photos of others');
select is((select count(*) from public.profiles), 1::bigint, 'customer sees only own profile');
select is((select count(*) from public.part_prices), 0::bigint, 'customer does not see the price list');

-- Nobody writes to tables directly
select throws_ok($$update public.service_requests set priority = 'urgent'$$, '42501', null, 'no direct updates');
select throws_ok($$delete from public.activity$$, '42501', null, 'no direct deletes');
select throws_ok($$update public.profiles set role = 'dispatcher'$$, '42501', null, 'cannot change own role');
select throws_ok(
  $$update public.profiles set customer_id = 'c0000000-0000-4000-8000-000000000002'$$,
  '42501', null, 'cannot join another customer');
select lives_ok(
  $$update public.profiles set phone = '1' where id = 'a0000000-0000-4000-8000-000000000002'$$, 'can edit own phone');
select throws_ok(
  $$select public.set_user_role('a0000000-0000-4000-8000-000000000004', 'dispatcher')$$,
  '42501', null, 'customers cannot hand out roles');

-- Technician (Joseph Okafor)
select set_config('request.jwt.claims', '{"sub": "a0000000-0000-4000-8000-000000000003", "role": "authenticated"}', true);
select set_eq('select id from public.service_requests', array['SR-4818', 'SR-4807', 'SR-4796'], 'technician sees own jobs');
select set_eq('select name from public.contacts', array['Ade Mensah', 'Priya Raman'], 'technician sees contacts of own jobs');
select is((select count(*) from public.invoices), 0::bigint, 'technician does not see invoices');
select throws_ok($$select public.start_job('SR-4811')$$, 'P0002', null, 'technician cannot start others'' jobs');

-- A sign-up asking to be a dispatcher is still a customer
reset role;
insert into auth.users (instance_id, id, aud, role, email, raw_user_meta_data)
values ('00000000-0000-0000-0000-000000000000', 'a0000000-0000-4000-8000-0000000000ff', 'authenticated', 'authenticated',
  'new@fieldops.example', '{"full_name": "New Person", "role": "dispatcher", "company": "Meridian Ltd"}');
select is((select role from public.profiles where id = 'a0000000-0000-4000-8000-0000000000ff'),
  'customer'::public.user_role, 'sign-ups are always customers');
set local role authenticated;
select set_config('request.jwt.claims', '{"sub": "a0000000-0000-4000-8000-0000000000ff", "role": "authenticated"}', true);
select is((select count(*) from public.service_requests), 0::bigint, 'a new customer starts with no requests');
select lives_ok(
  $$select public.create_request(p_equipment_name => 'Oven', p_category => 'electrical', p_description => 'Trips the breaker.', p_site => 'Shop')$$,
  'a new customer can report a fault');
select is((select array_agg(name) from public.customers where id <> 'c0000000-0000-4000-8000-000000000001'),
  array['Meridian Ltd'], 'using an existing company''s name makes a separate account');

select * from finish();
rollback;
