-- PRACFIELD-78. Uses the demo data.
begin;
create extension if not exists pgtap with schema extensions;
select plan(28);

create function pg_temp.act_as(p_user text) returns void language sql as $$
  select set_config('request.jwt.claims',
    json_build_object('sub', 'a0000000-0000-4000-8000-00000000000' || p_user, 'role', 'authenticated')::text, true);
$$;
create function pg_temp.sign_up(p_user text, p_email text, p_confirmed boolean) returns void language sql as $$
  insert into auth.users (instance_id, id, aud, role, email, email_confirmed_at, raw_user_meta_data)
  values ('00000000-0000-0000-0000-000000000000', ('a0000000-0000-4000-8000-00000000001' || p_user)::uuid,
    'authenticated', 'authenticated', p_email, case when p_confirmed then now() end, '{"full_name": "Typed Name"}');
$$;
create function pg_temp.role_of(p_user text) returns text language sql as $$
  select role::text from public.profiles where id = ('a0000000-0000-4000-8000-00000000001' || p_user)::uuid;
$$;

-- Only dispatch manages people.
set local role authenticated;
select pg_temp.act_as('2');
select throws_ok($$select public.save_technician('X Y', 'x@y.co')$$, '42501', null, 'customers cannot add engineers');
select throws_ok($$select public.add_customer('X', 'Y')$$, '42501', null, 'customers cannot add customers');
select throws_ok($$select public.rename_customer('c0000000-0000-4000-8000-000000000001', 'X')$$, '42501', null,
  'customers cannot rename companies');
select throws_ok($$select public.save_contact('c0000000-0000-4000-8000-000000000001', 'X')$$, '42501', null,
  'customers cannot add contacts');
select is_empty($$select 1 from public.technician_logins$$, 'customers cannot read engineers'' emails');
select pg_temp.act_as('3');
select throws_ok($$select public.save_technician('X Y', 'x@y.co')$$, '42501', null, 'engineers cannot add engineers');
select is_empty($$select 1 from public.technician_logins$$, 'nor read each other''s emails');

-- Engineers
select pg_temp.act_as('1');
select is((select engineer_id || ' ' || short_name from public.save_technician(' Alex  Morgan ', 'Alex@Example.com',
  '1', '{HVAC,""," Boilers"}')), 'ENG-2217 A. Morgan', 'an engineer gets the next ID and a short name');
select is((select skills from public.technicians where name = 'Alex Morgan'), '{Boilers,HVAC}'::text[], 'skills are tidied');
select is((select short_name from public.save_technician('Amy Morgan', 'amy@example.com')), 'Am. Morgan', 'short names stay unique');
select throws_ok($$select public.save_technician('B C', 'ALEX@example.com')$$, 'P0001',
  'That email already belongs to Alex Morgan.', 'one email, one engineer');
select throws_ok($$select public.save_technician('B C', 'priya@fieldops.example')$$, 'P0001',
  'That email already belongs to Priya Raman.', 'a customer cannot be made an engineer by accident');
select throws_ok($$select public.save_technician('B C', 'dispatch@fieldops.example')$$, 'P0001', null, 'nor can dispatch');
select throws_ok($$select public.save_technician('B C', 'nope')$$, 'P0001', 'Enter a valid email.', 'the email must be real');

reset role;
select pg_temp.sign_up('1', 'alex@example.com', false);
select is(pg_temp.role_of('1'), 'customer', 'an unconfirmed email links nothing');
update auth.users set email_confirmed_at = now() where id = 'a0000000-0000-4000-8000-000000000011';
select is(pg_temp.role_of('1'), 'technician', 'confirming it makes them the engineer');
select is((select profile_id from public.technicians where name = 'Alex Morgan'),
  'a0000000-0000-4000-8000-000000000011'::uuid, 'with their jobs');
select pg_temp.sign_up('2', 'stranger@example.com', true);
select is(pg_temp.role_of('2'), 'customer', 'other sign-ups stay customers');

set local role authenticated;
select is((select profile_id from public.save_technician('Sam Stone', 'stranger@example.com')),
  'a0000000-0000-4000-8000-000000000012'::uuid, 'somebody who signed up first is linked when added');
select is((select name from public.save_technician('Alexa Morgan', 'other@example.com',
  p_id => (select id from public.technicians where name = 'Alex Morgan'))), 'Alexa Morgan', 'dispatch edits an engineer');
select is((select email from public.technician_logins l join public.technicians t on t.id = l.technician_id
  where t.name = 'Alexa Morgan'), 'alex@example.com', 'but not the email they sign in with');

-- Customers
select throws_ok($$select public.add_customer('meridian ltd', 'A B')$$, 'P0001', null, 'company names are unique');
select throws_ok($$select public.add_customer('Orchard Foods', '')$$, 'P0001', 'Enter the contact''s name.', 'a customer needs a contact');
select is((select name from public.add_customer('Orchard Foods', 'Nina Patel', 'Owner', '1', 'nina@example.com')),
  'Orchard Foods', 'dispatch adds a customer');
reset role;
select pg_temp.sign_up('3', 'Nina@Example.com', true);
select is((select c.name from public.profiles p join public.customers c on c.id = p.customer_id
  where p.id = 'a0000000-0000-4000-8000-000000000013'), 'Orchard Foods', 'the contact''s sign-up joins that company');
set local role authenticated;
select lives_ok($$select public.create_request('hvac', 'Cold', 'Shop', p_equipment_name => 'Boiler',
  p_customer_id => (select id from public.customers where name = 'Orchard Foods'))$$, 'dispatch can raise its requests');
select is((select phone from public.save_contact((select customer_id from public.contacts where name = 'Nina Patel'),
  'Nina Patel', 'Owner', '2', 'nina@example.com', (select id from public.contacts where name = 'Nina Patel'))), '2',
  'dispatch edits a contact and keeps the email');
select is((select name from public.rename_customer((select id from public.customers where name = 'Orchard Foods'), 'Orchard Ltd')),
  'Orchard Ltd', 'dispatch renames a customer');

select * from finish();
rollback;
