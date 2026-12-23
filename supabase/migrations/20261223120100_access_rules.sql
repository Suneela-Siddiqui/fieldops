-- PRACFIELD-67: who can see what.
-- The apps read tables directly, filtered by these policies. They never write
-- to tables: every change goes through a function in the workflow migration.

create function private.my_role() returns public.user_role
language sql stable security definer set search_path = '' as $$
  select role from public.profiles where id = auth.uid();
$$;

create function private.is_dispatcher() returns boolean
language sql stable security definer set search_path = '' as $$
  select coalesce(private.my_role() = 'dispatcher', false);
$$;

create function private.my_customer_id() returns uuid
language sql stable security definer set search_path = '' as $$
  select customer_id from public.profiles where id = auth.uid() and role = 'customer';
$$;

create function private.my_technician_id() returns uuid
language sql stable security definer set search_path = '' as $$
  select t.id
  from public.technicians t
  join public.profiles p on p.id = t.profile_id
  where p.id = auth.uid() and p.role = 'technician';
$$;

create function private.can_see_request(p_request_id text) returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (
    select 1 from public.service_requests r
    where r.id = p_request_id
      and (private.is_dispatcher()
        or r.customer_id = private.my_customer_id()
        or r.technician_id = private.my_technician_id())
  );
$$;

-- Only the helpers used in policies are callable by signed-in users.
revoke all on all functions in schema private from public;
grant usage on schema private to authenticated;
grant execute on function
  private.is_dispatcher(), private.my_customer_id(), private.my_technician_id(), private.can_see_request(text)
  to authenticated;

-- Read-only for signed-in users, nothing for signed-out visitors.
revoke all on all tables in schema public from anon, authenticated;
revoke all on all sequences in schema public from anon, authenticated;
grant select on all tables in schema public to authenticated;
grant all on all tables in schema public to service_role;
grant all on all sequences in schema public to service_role;

alter table public.customers enable row level security;
alter table public.profiles enable row level security;
alter table public.contacts enable row level security;
alter table public.technicians enable row level security;
alter table public.equipment enable row level security;
alter table public.service_requests enable row level security;
alter table public.checklist_items enable row level security;
alter table public.request_checks enable row level security;
alter table public.request_parts enable row level security;
alter table public.attachments enable row level security;
alter table public.activity enable row level security;
alter table public.billing_rates enable row level security;
alter table public.labour_hours enable row level security;
alter table public.part_prices enable row level security;
alter table public.invoices enable row level security;
alter table public.invoice_lines enable row level security;

create policy "read visible requests" on public.service_requests for select to authenticated
  using (
    (select private.is_dispatcher())
    or customer_id = (select private.my_customer_id())
    or technician_id = (select private.my_technician_id())
  );

-- Everything hanging off a request follows the request.
create policy "read with request" on public.request_checks for select to authenticated
  using (private.can_see_request(request_id));
create policy "read with request" on public.request_parts for select to authenticated
  using (private.can_see_request(request_id));
create policy "read with request" on public.attachments for select to authenticated
  using (private.can_see_request(request_id));
create policy "read with request" on public.activity for select to authenticated
  using (private.can_see_request(request_id));

-- A technician sees the customer, contact and equipment of their own jobs.
-- The subqueries on service_requests are themselves filtered by its policy.
create policy "read own or on a job" on public.customers for select to authenticated
  using (
    (select private.is_dispatcher())
    or id = (select private.my_customer_id())
    or exists (select 1 from public.service_requests r where r.customer_id = customers.id)
  );
create policy "read own or on a job" on public.contacts for select to authenticated
  using (
    (select private.is_dispatcher())
    or customer_id = (select private.my_customer_id())
    or exists (select 1 from public.service_requests r where r.contact_id = contacts.id)
  );
create policy "read own or on a job" on public.equipment for select to authenticated
  using (
    (select private.is_dispatcher())
    or customer_id = (select private.my_customer_id())
    or exists (select 1 from public.service_requests r where r.equipment_id = equipment.id)
  );

-- Customers see the engineer coming to them, not the whole roster.
create policy "read self or assigned" on public.technicians for select to authenticated
  using (
    (select private.is_dispatcher())
    or id = (select private.my_technician_id())
    or exists (select 1 from public.service_requests r where r.technician_id = technicians.id)
  );

create policy "read self" on public.profiles for select to authenticated
  using (id = (select auth.uid()) or (select private.is_dispatcher()));

-- People can edit their own name and phone. The column grant keeps the role
-- and customer out of reach.
grant update (full_name, phone) on public.profiles to authenticated;
create policy "update self" on public.profiles for update to authenticated
  using (id = (select auth.uid())) with check (id = (select auth.uid()));

create policy "read checklists" on public.checklist_items for select to authenticated using (true);

create policy "dispatchers read rates" on public.billing_rates for select to authenticated
  using ((select private.is_dispatcher()));
create policy "dispatchers read hours" on public.labour_hours for select to authenticated
  using ((select private.is_dispatcher()));
create policy "dispatchers read prices" on public.part_prices for select to authenticated
  using ((select private.is_dispatcher()));

-- Technicians don't see billing.
create policy "read own invoices" on public.invoices for select to authenticated
  using (
    (select private.is_dispatcher())
    or exists (
      select 1 from public.service_requests r
      where r.id = invoices.request_id and r.customer_id = (select private.my_customer_id())
    )
  );
create policy "read with invoice" on public.invoice_lines for select to authenticated
  using (exists (select 1 from public.invoices i where i.id = invoice_lines.invoice_id));
