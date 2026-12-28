-- PRACFIELD-70: demo data, the same eight requests the app shipped with.
-- Loaded by `supabase db reset` on your own machine. The password below is
-- public, so don't load this file into a hosted project with real data.

-- Logins (password for all: fieldops-demo) ----------------------------------

insert into auth.users
  (instance_id, id, aud, role, email, encrypted_password, email_confirmed_at,
   raw_app_meta_data, raw_user_meta_data, created_at, updated_at,
   confirmation_token, recovery_token, email_change, email_change_token_new)
select '00000000-0000-0000-0000-000000000000', u.id::uuid, 'authenticated', 'authenticated', u.email,
  extensions.crypt('fieldops-demo', extensions.gen_salt('bf')), now(),
  '{"provider": "email", "providers": ["email"]}', jsonb_build_object('full_name', u.full_name), now(), now(),
  '', '', '', ''
from (values
  ('a0000000-0000-4000-8000-000000000001', 'dispatch@fieldops.example', 'A. Sohail'),
  ('a0000000-0000-4000-8000-000000000002', 'priya@fieldops.example', 'Priya Raman'),
  ('a0000000-0000-4000-8000-000000000003', 'eng-2214@fieldops.example', 'Joseph Okafor'),
  ('a0000000-0000-4000-8000-000000000004', 'tom@fieldops.example', 'Tom Ellery'),
  ('a0000000-0000-4000-8000-000000000005', 'eng-2216@fieldops.example', 'Marco Vella')
) as u (id, email, full_name);

insert into auth.identities (id, user_id, provider_id, provider, identity_data, last_sign_in_at, created_at, updated_at)
select gen_random_uuid(), id, id::text, 'email',
  jsonb_build_object('sub', id::text, 'email', email, 'email_verified', true), now(), now(), now()
from auth.users where email like '%@fieldops.example';

-- Accounts ------------------------------------------------------------------

insert into public.customers (id, name) values
  ('c0000000-0000-4000-8000-000000000001', 'Meridian Ltd'),
  ('c0000000-0000-4000-8000-000000000002', 'Bramble Foods'),
  ('c0000000-0000-4000-8000-000000000003', 'Kestrel House'),
  ('c0000000-0000-4000-8000-000000000004', 'Northgate Depot'),
  ('c0000000-0000-4000-8000-000000000005', 'Aldwych Retail');

update public.profiles set role = 'dispatcher' where id = 'a0000000-0000-4000-8000-000000000001';
update public.profiles set role = 'technician'
where id in ('a0000000-0000-4000-8000-000000000003', 'a0000000-0000-4000-8000-000000000005');
update public.profiles set customer_id = 'c0000000-0000-4000-8000-000000000001'
where id = 'a0000000-0000-4000-8000-000000000002';
update public.profiles set customer_id = 'c0000000-0000-4000-8000-000000000002'
where id = 'a0000000-0000-4000-8000-000000000004';

insert into public.contacts (customer_id, profile_id, name, job_title, phone, email)
select c.id, v.profile_id::uuid, v.name, v.job_title, v.phone, v.email
from (values
  ('Meridian Ltd', 'a0000000-0000-4000-8000-000000000002', 'Priya Raman', 'Facilities Manager', '+44 7700 900412', 'priya@fieldops.example'),
  ('Bramble Foods', 'a0000000-0000-4000-8000-000000000004', 'Tom Ellery', 'Kitchen Manager', '+44 7700 900518', 'tom@fieldops.example'),
  ('Kestrel House', null, 'Ade Mensah', 'Building Manager', '+44 7700 900233', 'ade@fieldops.example'),
  ('Northgate Depot', null, 'Lena Fischer', 'Site Lead', '+44 7700 900671', 'lena@fieldops.example'),
  ('Aldwych Retail', null, 'Owen Price', 'Store Manager', '+44 7700 900794', 'owen@fieldops.example')
) as v (customer, profile_id, name, job_title, phone, email)
join public.customers c on c.name = v.customer;

insert into public.technicians (profile_id, engineer_id, name, short_name, skills, phone, availability_note) values
  ('a0000000-0000-4000-8000-000000000003', 'ENG-2214', 'Joseph Okafor', 'J. Okafor',
    '{HVAC,Plumbing,Boilers}', '+44 7700 900145', 'HVAC certified · 3.2 km away · free 13:00'),
  (null, 'ENG-2215', 'Sara Hartley', 'S. Hartley',
    '{HVAC,Refrigeration}', '+44 7700 900162', 'HVAC certified · 8.7 km away · free 15:30'),
  ('a0000000-0000-4000-8000-000000000005', 'ENG-2216', 'Marco Vella', 'M. Vella',
    '{Electrical,"Doors & shutters","Rooftop access"}', '+44 7700 900187', 'Rooftop access trained · free tomorrow');

insert into public.technician_logins (technician_id, email)
select id, lower(engineer_id) || '@fieldops.example' from public.technicians;

insert into public.equipment (customer_id, tag, name, serial, details)
select c.id, v.tag, v.name, v.serial, v.details::jsonb
from (values
  ('Meridian Ltd', 'RTU-04', 'Rooftop unit RTU-04', 'SN 88-2291-C',
    '{"Model": "Daikin VRV-IV", "Installed": "Mar 2021", "Last service": "14 Jun 2026", "Warranty": "Active to 2027"}'),
  ('Bramble Foods', 'FRZ-02', 'Walk-in freezer FRZ-02', 'SN 41-0087-F', '{}'),
  ('Kestrel House', 'BLR-01', 'Boiler BLR-01', 'SN 12-5530-B', '{}'),
  ('Northgate Depot', 'DR-07', 'Loading bay door DR-07', '', '{}'),
  ('Aldwych Retail', 'CMP-03', 'Compressor CMP-03', '', '{}'),
  ('Meridian Ltd', 'THR-11', 'Thermostat THR-11', '', '{}'),
  ('Meridian Ltd', 'FCU-12', 'Fan coil unit FCU-12', 'SN 73-1102-A',
    '{"Model": "Carrier 42N", "Installed": "Jan 2020", "Last service": "18 Sep 2026"}'),
  ('Bramble Foods', 'EXT-05', 'Extractor fan EXT-05', '', '{}')
) as v (customer, tag, name, serial, details)
join public.customers c on c.name = v.customer;

-- Requests ------------------------------------------------------------------
-- Times are relative to now, so the demo always has on-track, at-risk and
-- overdue requests.

insert into public.service_requests
  (id, title, description, category, customer_id, equipment_id, contact_id, site, priority, status, technician_id,
   created_at, sla_due, scheduled_for, started_at, resolved_at, outcome, diagnosis)
select v.id, v.title, v.description, v.category::public.request_category, e.customer_id, e.id, c.id, v.site,
  v.priority::public.request_priority, v.status::public.request_status, t.id,
  now() - v.age::interval, now() + v.due::interval,
  date_trunc('day', now()) + v.visit::interval, date_trunc('day', now()) + v.started::interval,
  now() - v.resolved::interval, case when v.status = 'resolved' then 'fixed'::public.visit_outcome end, v.diagnosis
from (values
  ('SR-4821', 'Rooftop unit blowing warm air',
    'Unit is running but blowing warm air. Started around 6am and got worse through the day. Second floor offices are now at 27°C and staff have been moved downstairs. Roof access is via the north stairwell, key held at reception.',
    'hvac', 'RTU-04', 'Meridian House, Floor 2', 'urgent', 'new', null,
    '1 hour 46 minutes', '2 hours 14 minutes', null, null, null, null),
  ('SR-4820', 'Walk-in freezer icing on coil',
    'Heavy ice build-up on the evaporator coil. Door seal looks fine. Temperature is holding for now but creeping up between defrost cycles.',
    'hvac', 'FRZ-02', 'Bramble Foods, Kitchen 1', 'high', 'new', null,
    '4 hours 20 minutes', '3 hours 40 minutes', null, null, null, null),
  ('SR-4818', 'Boiler pressure dropping overnight',
    'Pressure falls from 1.5 to 0.6 bar overnight. No visible leaks at the boiler. Topped up twice this week.',
    'plumbing', 'BLR-01', 'Kestrel House, Plant room', 'high', 'assigned', 'J. Okafor',
    '8 hours 25 minutes', '-25 minutes', '14 hours', null, null, null),
  ('SR-4815', 'Loading bay door will not latch',
    'Roller door closes but the latch does not engage, so the bay cannot be locked overnight.',
    'electrical', 'DR-07', 'Northgate Depot, Bay 7', 'normal', 'in_progress', 'M. Vella',
    '17 hours 30 minutes', '6 hours 30 minutes', '9 hours 30 minutes', '9 hours 42 minutes', null,
    'Latch solenoid not engaging; coil reads open circuit. Replacement solenoid needed.'),
  ('SR-4811', 'Compressor noise on start-up',
    'Loud knocking for about ten seconds every time the compressor starts.',
    'hvac', 'CMP-03', 'Aldwych Retail, Back of house', 'normal', 'assigned', 'S. Hartley',
    '5 hours', '19 hours', '34 hours', null, null, null),
  ('SR-4807', 'Thermostat reading 6° low',
    'Wall thermostat in the boardroom reads about 6° below a handheld thermometer.',
    'electrical', 'THR-11', 'Meridian House, Boardroom', 'low', 'parts_hold', 'J. Okafor',
    '2 days', null, null, null, null, null),
  ('SR-4802', 'Extractor fan vibration in kitchen',
    'Fan rattles at high speed. Bearing replaced and balanced.',
    'hvac', 'EXT-05', 'Bramble Foods, Kitchen 2', 'low', 'resolved', 'M. Vella',
    '3 days', null, null, null, '1 day', null),
  ('SR-4796', 'Fan coil unit leaking into ceiling',
    'Water dripping from the ceiling void above the meeting room. Fan coil unit drip tray overflowing.',
    'hvac', 'FCU-12', 'Meridian House, Floor 3', 'normal', 'resolved', 'J. Okafor',
    '4 days', null, null, null, '2 days',
    'Condensate pump failed and drain hose split. Replaced both and cleared the drip tray.')
) as v (id, title, description, category, tag, site, priority, status, technician,
        age, due, visit, started, resolved, diagnosis)
join public.equipment e on e.tag = v.tag
join public.contacts c on c.customer_id = e.customer_id
left join public.technicians t on t.short_name = v.technician;

update public.service_requests
set outcome = 'fixed', work_summary = diagnosis, signed_off_by = 'Priya Raman'
where id = 'SR-4796';

insert into public.request_parts (request_id, name, quantity) values
  ('SR-4815', 'Latch solenoid 24V', 1),
  ('SR-4796', 'Condensate pump', 1),
  ('SR-4796', 'Drain hose 2 m', 1);

insert into public.request_checks (request_id, item_id)
select r.id, i.id
from public.service_requests r join public.checklist_items i on i.category = r.category
where r.status = 'resolved';

insert into public.attachments (request_id, file_name, caption) values
  ('SR-4821', 'IMG_4471.jpg', 'roof unit, wide'),
  ('SR-4821', 'IMG_4472.jpg', 'control panel'),
  ('SR-4821', 'IMG_4473.jpg', 'serial plate'),
  ('SR-4820', 'IMG_2210.jpg', 'iced coil');

insert into public.activity (request_id, kind, title, body, created_at)
select r.id, 'created', 'Request created', 'Reported by ' || c.name || ', ' || c.job_title || '.', r.created_at
from public.service_requests r join public.contacts c on c.id = r.contact_id
order by r.created_at;

insert into public.activity (request_id, kind, title, body, created_at) values
  ('SR-4821', 'escalated', 'Priority raised to Urgent',
    'Auto-escalated: second floor above 26°C for more than two hours.', now() - interval '1 hour 39 minutes'),
  ('SR-4821', 'note', 'Customer note added',
    'Roof access via north stairwell, key at reception. Site open until 18:00.', now() - interval '1 hour 17 minutes');

select private.raise_invoice(r) from public.service_requests r where r.status = 'resolved';

insert into public.payment_details (account_name, bank_name, account_number, instructions)
values ('FieldOps Demo Ltd', 'Example Bank', '00-00-00 12345678', 'Demo details. Do not send money.');
