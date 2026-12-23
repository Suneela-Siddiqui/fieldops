-- PRACFIELD-66: tables behind the web and mobile apps.
-- The enums mirror the Dart enums in lib/models/.

create type public.user_role as enum ('dispatcher', 'customer', 'technician');
create type public.request_status as enum ('new', 'assigned', 'in_progress', 'parts_hold', 'resolved');
create type public.request_priority as enum ('urgent', 'high', 'normal', 'low');
create type public.request_category as enum ('hvac', 'plumbing', 'electrical');
create type public.visit_outcome as enum ('fixed', 'needs_parts', 'not_a_fault');
create type public.activity_kind as enum ('created', 'escalated', 'note', 'assigned', 'status_change');

-- Accounts ------------------------------------------------------------------

create table public.customers (
  id uuid primary key default gen_random_uuid(),
  name text not null check (length(trim(name)) > 0),
  created_at timestamptz not null default now()
);

-- One row per login. The role decides what the person can see and do.
create table public.profiles (
  id uuid primary key references auth.users (id) on delete cascade,
  role public.user_role not null default 'customer',
  full_name text not null default '',
  phone text not null default '',
  customer_id uuid references public.customers (id) on delete set null,
  created_at timestamptz not null default now()
);
create index on public.profiles (customer_id);

create table public.contacts (
  id uuid primary key default gen_random_uuid(),
  customer_id uuid not null references public.customers (id) on delete cascade,
  profile_id uuid unique references public.profiles (id) on delete set null,
  name text not null,
  job_title text not null default '',
  phone text not null default '',
  email text not null default ''
);
create index on public.contacts (customer_id);

create table public.technicians (
  id uuid primary key default gen_random_uuid(),
  profile_id uuid unique references public.profiles (id) on delete set null,
  engineer_id text not null unique check (engineer_id ~ '^ENG-[0-9]{4}$'),
  name text not null,
  short_name text not null unique,
  skills text[] not null default '{}',
  phone text not null default '',
  availability_note text not null default '',
  created_at timestamptz not null default now()
);

create sequence public.equipment_tag_seq start 22;

create table public.equipment (
  id uuid primary key default gen_random_uuid(),
  customer_id uuid not null references public.customers (id) on delete cascade,
  tag text not null default 'EQ-' || nextval('public.equipment_tag_seq'),
  name text not null check (length(trim(name)) > 0),
  serial text not null default '',
  details jsonb not null default '{}',
  unique (customer_id, tag)
);

-- Requests ------------------------------------------------------------------

create sequence public.request_number_seq start 4822;

create table public.service_requests (
  id text primary key default 'SR-' || nextval('public.request_number_seq'),
  title text not null,
  description text not null,
  category public.request_category not null,
  customer_id uuid not null references public.customers (id),
  equipment_id uuid not null references public.equipment (id),
  contact_id uuid not null references public.contacts (id),
  site text not null,
  priority public.request_priority not null default 'normal',
  status public.request_status not null default 'new',
  technician_id uuid references public.technicians (id),
  sla_due timestamptz,
  scheduled_for timestamptz,
  started_at timestamptz,
  resolved_at timestamptz,
  outcome public.visit_outcome,
  diagnosis text,
  signed_off_by text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  check (status = 'new' or technician_id is not null),
  check ((status = 'resolved') = (resolved_at is not null))
);
create index on public.service_requests (customer_id, created_at desc);
create index on public.service_requests (technician_id, scheduled_for);
create index on public.service_requests (created_at desc);
create index on public.service_requests (equipment_id);

-- The service checklist for each kind of job.
create table public.checklist_items (
  id int generated always as identity primary key,
  category public.request_category not null,
  position int not null,
  label text not null,
  required boolean not null default true,
  unique (category, position)
);

create table public.request_checks (
  request_id text not null references public.service_requests (id) on delete cascade,
  item_id int not null references public.checklist_items (id),
  checked_at timestamptz not null default now(),
  primary key (request_id, item_id)
);

create table public.request_parts (
  id uuid primary key default gen_random_uuid(),
  request_id text not null references public.service_requests (id) on delete cascade,
  name text not null check (length(trim(name)) > 0),
  quantity int not null check (quantity > 0)
);
create unique index request_parts_name_key on public.request_parts (request_id, lower(name));

create table public.attachments (
  id uuid primary key default gen_random_uuid(),
  request_id text not null references public.service_requests (id) on delete cascade,
  -- Null for demo photos, which have a name but no file.
  storage_path text unique,
  file_name text not null,
  caption text not null default '',
  uploaded_by uuid references public.profiles (id) on delete set null,
  created_at timestamptz not null default now()
);
create index on public.attachments (request_id, created_at);

create table public.activity (
  id bigint generated always as identity primary key,
  request_id text not null references public.service_requests (id) on delete cascade,
  kind public.activity_kind not null,
  title text not null,
  body text not null default '',
  actor_id uuid references public.profiles (id) on delete set null,
  created_at timestamptz not null default now()
);
create index on public.activity (request_id, id);

-- Billing -------------------------------------------------------------------

-- A single row of rates.
create table public.billing_rates (
  id boolean primary key default true check (id),
  callout_fee numeric(10, 2) not null,
  labour_rate numeric(10, 2) not null,
  vat_rate numeric(4, 3) not null,
  default_part_price numeric(10, 2) not null
);

create table public.labour_hours (
  category public.request_category primary key,
  hours numeric(5, 2) not null
);

create table public.part_prices (
  name text primary key,
  unit_price numeric(10, 2) not null check (unit_price >= 0)
);
create unique index part_prices_name_key on public.part_prices (lower(name));

create table public.invoices (
  id uuid primary key default gen_random_uuid(),
  request_id text not null unique references public.service_requests (id),
  number text not null unique,
  subtotal numeric(10, 2) not null,
  vat numeric(10, 2) not null,
  total numeric(10, 2) not null,
  issued_at timestamptz not null default now(),
  paid_at timestamptz
);

create table public.invoice_lines (
  id bigint generated always as identity primary key,
  invoice_id uuid not null references public.invoices (id) on delete cascade,
  label text not null,
  quantity numeric(10, 2) not null,
  unit_price numeric(10, 2) not null,
  amount numeric(10, 2) generated always as (round(quantity * unit_price, 2)) stored
);
create index on public.invoice_lines (invoice_id);

-- Reference data ------------------------------------------------------------

insert into public.checklist_items (category, position, label, required) values
  ('hvac', 1, 'Isolate power to the unit', true),
  ('hvac', 2, 'Check refrigerant pressures', true),
  ('hvac', 3, 'Inspect and clean filters', false),
  ('hvac', 4, 'Test thermostat response', true),
  ('hvac', 5, 'Confirm normal operation with the customer', true),
  ('plumbing', 1, 'Isolate the water supply', true),
  ('plumbing', 2, 'Check joints and valves for leaks', true),
  ('plumbing', 3, 'Test system pressure', true),
  ('plumbing', 4, 'Clean up the work area', false),
  ('plumbing', 5, 'Confirm normal operation with the customer', true),
  ('electrical', 1, 'Isolate and lock off the circuit', true),
  ('electrical', 2, 'Prove the circuit is dead', true),
  ('electrical', 3, 'Inspect wiring and terminals', true),
  ('electrical', 4, 'Test breaker / RCD operation', false),
  ('electrical', 5, 'Confirm normal operation with the customer', true);

insert into public.billing_rates (callout_fee, labour_rate, vat_rate, default_part_price)
values (45, 85, 0.2, 25);

insert into public.labour_hours (category, hours) values
  ('hvac', 1.5), ('electrical', 1), ('plumbing', 1);

insert into public.part_prices (name, unit_price) values
  ('Condensate pump', 68), ('Drain hose 2 m', 12.5), ('Latch solenoid 24V', 39);

-- Triggers ------------------------------------------------------------------

-- Helpers live in a schema the API does not expose.
create schema private;

create function private.sla_window(p public.request_priority) returns interval
language sql immutable set search_path = '' as $$
  select case p
    when 'urgent' then interval '4 hours'
    when 'high' then interval '8 hours'
    when 'normal' then interval '24 hours'
    when 'low' then interval '72 hours'
  end;
$$;

create function private.touch_updated_at() returns trigger
language plpgsql set search_path = '' as $$
begin
  new.updated_at := now();
  return new;
end;
$$;

create trigger touch_updated_at before update on public.service_requests
  for each row execute function private.touch_updated_at();

-- Every sign-up gets a customer profile. The role is never read from the
-- sign-up form, because the person signing up controls what it sends.
create function private.handle_new_user() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  insert into public.profiles (id, full_name, phone)
  values (
    new.id,
    coalesce(nullif(trim(new.raw_user_meta_data ->> 'full_name'), ''), split_part(coalesce(new.email, ''), '@', 1)),
    coalesce(new.raw_user_meta_data ->> 'phone', '')
  );
  return new;
end;
$$;

create trigger on_auth_user_created after insert on auth.users
  for each row execute function private.handle_new_user();
