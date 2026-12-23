-- PRACFIELD-68: everything the apps can change, one function per action.
-- Each function checks the caller's role, applies the change and writes the
-- timeline entry together, so the two can't drift apart.

-- Helpers -------------------------------------------------------------------

create function private.require_role(variadic p_roles public.user_role[]) returns void
language plpgsql stable security definer set search_path = '' as $$
begin
  if not coalesce(private.my_role() = any (p_roles), false) then
    raise exception 'You are not allowed to do this.' using errcode = '42501';
  end if;
end;
$$;

-- Finds an open request the caller can see and locks it until the end of the
-- transaction, so two people can't change it at the same moment.
create function private.lock_open_request(p_request_id text) returns public.service_requests
language plpgsql security definer set search_path = '' as $$
declare
  r public.service_requests;
begin
  select * into r from public.service_requests where id = p_request_id for update;
  if not found or not private.can_see_request(p_request_id) then
    raise exception 'Request % was not found.', p_request_id using errcode = 'P0002';
  end if;
  if r.status = 'resolved' then
    raise exception 'Request % is already resolved.', p_request_id using errcode = 'P0001';
  end if;
  return r;
end;
$$;

create function private.log(p_request_id text, p_kind public.activity_kind, p_title text, p_body text default '')
returns void
language sql security definer set search_path = '' as $$
  insert into public.activity (request_id, kind, title, body, actor_id)
  values (p_request_id, p_kind, p_title, p_body, auth.uid());
$$;

create function private.my_name() returns text
language sql stable security definer set search_path = '' as $$
  select coalesce(
    (select short_name from public.technicians where id = private.my_technician_id()),
    (select nullif(full_name, '') from public.profiles where id = auth.uid()),
    'Someone'
  );
$$;

-- A new customer has no account until their first request.
create function private.ensure_my_customer() returns uuid
language plpgsql security definer set search_path = '' as $$
declare
  me public.profiles;
  v_customer uuid;
begin
  select * into me from public.profiles where id = auth.uid() for update;
  v_customer := me.customer_id;
  if v_customer is null then
    insert into public.customers (name) values (coalesce(nullif(trim(me.full_name), ''), 'New customer'))
    returning id into v_customer;
    update public.profiles set customer_id = v_customer where id = me.id;
  end if;
  insert into public.contacts (customer_id, profile_id, name, phone, email)
  select v_customer, me.id, coalesce(nullif(trim(me.full_name), ''), 'Customer'), me.phone, coalesce(u.email, '')
  from auth.users u where u.id = me.id
  on conflict (profile_id) do nothing;
  return v_customer;
end;
$$;

create function private.raise_invoice(r public.service_requests) returns void
language plpgsql security definer set search_path = '' as $$
declare
  rates public.billing_rates;
  v_hours numeric;
  v_invoice uuid;
  v_subtotal numeric;
begin
  select * into strict rates from public.billing_rates;
  select hours into strict v_hours from public.labour_hours where category = r.category;

  insert into public.invoices (request_id, number, subtotal, vat, total)
  values (r.id, 'INV-' || replace(r.id, 'SR-', ''), 0, 0, 0)
  returning id into v_invoice;

  insert into public.invoice_lines (invoice_id, label, quantity, unit_price) values
    (v_invoice, 'Call-out', 1, rates.callout_fee),
    (v_invoice, 'Labour (' || trim_scale(v_hours) || ' h)', v_hours, rates.labour_rate);
  insert into public.invoice_lines (invoice_id, label, quantity, unit_price)
  select v_invoice, p.name, p.quantity, coalesce(pp.unit_price, rates.default_part_price)
  from public.request_parts p
  left join public.part_prices pp on lower(pp.name) = lower(p.name)
  where p.request_id = r.id
  order by p.name;

  select sum(amount) into v_subtotal from public.invoice_lines where invoice_id = v_invoice;
  update public.invoices
  set subtotal = v_subtotal,
      vat = round(v_subtotal * rates.vat_rate, 2),
      total = v_subtotal + round(v_subtotal * rates.vat_rate, 2)
  where id = v_invoice;
end;
$$;

create function private.require_in_progress(r public.service_requests) returns void
language plpgsql stable set search_path = '' as $$
begin
  if r.status <> 'in_progress' then
    raise exception 'Start the job first.' using errcode = 'P0001';
  end if;
end;
$$;

create function private.require_checklist(r public.service_requests) returns void
language plpgsql stable security definer set search_path = '' as $$
begin
  if exists (
    select 1 from public.checklist_items i
    where i.category = r.category and i.required
      and not exists (select 1 from public.request_checks c where c.request_id = r.id and c.item_id = i.id)
  ) then
    raise exception 'Finish the required checklist items first.' using errcode = 'P0001';
  end if;
end;
$$;

-- Customers and dispatchers -------------------------------------------------

-- Customers raise requests for themselves; dispatchers name the customer.
-- Pass p_equipment_id for registered equipment, or p_equipment_name to add new.
create function public.create_request(
  p_category public.request_category,
  p_description text,
  p_site text,
  p_priority public.request_priority default 'normal',
  p_equipment_id uuid default null,
  p_equipment_name text default null,
  p_customer_id uuid default null
) returns public.service_requests
language plpgsql security definer set search_path = '' as $$
declare
  r public.service_requests;
  v_customer uuid;
  v_contact public.contacts;
  v_equipment public.equipment;
  v_description text := trim(coalesce(p_description, ''));
  v_title text;
begin
  perform private.require_role('customer', 'dispatcher');

  if private.is_dispatcher() then
    v_customer := p_customer_id;
    if v_customer is null then
      raise exception 'Choose a customer.' using errcode = 'P0001';
    end if;
  else
    v_customer := private.ensure_my_customer();
  end if;

  -- Prefer the person asking, then the account's first contact.
  select * into v_contact from public.contacts
  where customer_id = v_customer
  order by (profile_id = auth.uid()) desc nulls last, name
  limit 1;
  if not found then
    raise exception 'This customer has no contact.' using errcode = 'P0001';
  end if;

  if p_equipment_id is not null then
    select * into v_equipment from public.equipment where id = p_equipment_id and customer_id = v_customer;
    if not found then
      raise exception 'That equipment was not found.' using errcode = 'P0002';
    end if;
  elsif trim(coalesce(p_equipment_name, '')) <> '' then
    insert into public.equipment (customer_id, name) values (v_customer, trim(p_equipment_name))
    returning * into v_equipment;
  else
    raise exception 'Choose the equipment.' using errcode = 'P0001';
  end if;

  v_title := trim(split_part(split_part(v_description, E'\n', 1), '.', 1));
  if v_title = '' then
    v_title := v_equipment.name || ' needs attention';
  elsif length(v_title) > 60 then
    v_title := left(v_title, 57) || '…';
  end if;

  insert into public.service_requests
    (title, description, category, customer_id, equipment_id, contact_id, site, priority, sla_due)
  values (
    v_title, coalesce(nullif(v_description, ''), 'No description given.'), p_category, v_customer,
    v_equipment.id, v_contact.id, trim(p_site), p_priority, now() + private.sla_window(p_priority)
  )
  returning * into r;

  perform private.log(r.id, 'created', 'Request created', 'Submitted by ' || private.my_name() || '.');
  return r;
end;
$$;

create function public.assign_technician(p_request_id text, p_technician_id uuid)
returns public.service_requests
language plpgsql security definer set search_path = '' as $$
declare
  r public.service_requests;
  t public.technicians;
begin
  perform private.require_role('dispatcher');
  r := private.lock_open_request(p_request_id);
  select * into t from public.technicians where id = p_technician_id;
  if not found then
    raise exception 'That technician was not found.' using errcode = 'P0002';
  end if;
  if r.technician_id = t.id then
    return r;
  end if;

  update public.service_requests
  set technician_id = t.id, status = case when status = 'new' then 'assigned' else status end
  where id = r.id returning * into r;
  perform private.log(r.id, 'assigned', 'Assigned to ' || t.name, t.availability_note);
  return r;
end;
$$;

-- The SLA deadline stays as promised when the request was raised.
create function public.set_priority(p_request_id text, p_priority public.request_priority)
returns public.service_requests
language plpgsql security definer set search_path = '' as $$
declare
  r public.service_requests;
  v_old public.request_priority;
  v_raised boolean;
begin
  perform private.require_role('dispatcher');
  r := private.lock_open_request(p_request_id);
  v_old := r.priority;
  if v_old = p_priority then
    return r;
  end if;
  v_raised := p_priority < v_old; -- the enum runs from urgent to low

  update public.service_requests set priority = p_priority where id = r.id returning * into r;
  perform private.log(
    r.id,
    case when v_raised then 'escalated' else 'note' end::public.activity_kind,
    'Priority ' || case when v_raised then 'raised' else 'lowered' end || ' to ' || initcap(p_priority::text),
    'Changed by the dispatcher from ' || initcap(v_old::text) || '.'
  );
  return r;
end;
$$;

create function public.schedule_visit(p_request_id text, p_when timestamptz)
returns public.service_requests
language plpgsql security definer set search_path = '' as $$
declare
  r public.service_requests;
begin
  perform private.require_role('dispatcher');
  r := private.lock_open_request(p_request_id);
  if r.technician_id is null then
    raise exception 'Assign a technician first.' using errcode = 'P0001';
  end if;
  if p_when is null then
    raise exception 'Choose a time.' using errcode = 'P0001';
  end if;

  update public.service_requests set scheduled_for = p_when where id = r.id returning * into r;
  -- The apps show scheduled_for in the viewer's own time zone.
  perform private.log(r.id, 'assigned', 'Visit scheduled',
    (select short_name from public.technicians where id = r.technician_id) || ' will attend.');
  return r;
end;
$$;

create function public.add_note(p_request_id text, p_note text) returns void
language plpgsql security definer set search_path = '' as $$
declare
  r public.service_requests;
begin
  perform private.require_role('dispatcher', 'customer', 'technician');
  r := private.lock_open_request(p_request_id);
  if trim(coalesce(p_note, '')) = '' then
    raise exception 'Write a note first.' using errcode = 'P0001';
  end if;
  perform private.log(r.id, 'note', initcap(private.my_role()::text) || ' note added', trim(p_note));
end;
$$;

-- Marks an invoice paid. No money moves: there is no payment provider yet.
create function public.pay_invoice(p_invoice_id uuid) returns public.invoices
language plpgsql security definer set search_path = '' as $$
declare
  v public.invoices;
begin
  perform private.require_role('customer');
  update public.invoices i set paid_at = coalesce(i.paid_at, now())
  where i.id = p_invoice_id and private.can_see_request(i.request_id)
  returning * into v;
  if not found then
    raise exception 'That invoice was not found.' using errcode = 'P0002';
  end if;
  return v;
end;
$$;

-- Technicians ---------------------------------------------------------------
-- A technician only ever sees their own jobs, so lock_open_request also stops
-- them from changing anyone else's.

create function public.start_job(p_request_id text) returns public.service_requests
language plpgsql security definer set search_path = '' as $$
declare
  r public.service_requests;
  v_resuming boolean;
begin
  perform private.require_role('technician');
  r := private.lock_open_request(p_request_id);
  if r.status = 'in_progress' then
    return r;
  end if;
  v_resuming := r.started_at is not null;

  update public.service_requests
  set status = 'in_progress', started_at = coalesce(started_at, now())
  where id = r.id returning * into r;
  perform private.log(r.id, 'status_change',
    case when v_resuming then 'Job resumed' else 'Job started' end,
    private.my_name() || case when v_resuming then ' resumed' else ' started' end || ' work on site.');
  return r;
end;
$$;

create function public.save_diagnosis(p_request_id text, p_text text) returns public.service_requests
language plpgsql security definer set search_path = '' as $$
declare
  r public.service_requests;
  v_text text := trim(coalesce(p_text, ''));
  v_first boolean;
begin
  perform private.require_role('technician');
  r := private.lock_open_request(p_request_id);
  if v_text = '' or v_text = r.diagnosis then
    return r;
  end if;
  v_first := r.diagnosis is null;

  update public.service_requests set diagnosis = v_text where id = r.id returning * into r;
  perform private.log(r.id, 'note', case when v_first then 'Diagnosis recorded' else 'Diagnosis updated' end, v_text);
  return r;
end;
$$;

create function public.set_check(p_request_id text, p_item_id int, p_done boolean) returns void
language plpgsql security definer set search_path = '' as $$
declare
  r public.service_requests;
begin
  perform private.require_role('technician');
  r := private.lock_open_request(p_request_id);
  if not exists (select 1 from public.checklist_items where id = p_item_id and category = r.category) then
    raise exception 'That checklist item is not part of this job.' using errcode = 'P0002';
  end if;
  if p_done then
    insert into public.request_checks (request_id, item_id) values (r.id, p_item_id) on conflict do nothing;
  else
    delete from public.request_checks where request_id = r.id and item_id = p_item_id;
  end if;
end;
$$;

-- Adds a part, or tops up the quantity if it is already listed.
create function public.add_part(p_request_id text, p_name text, p_quantity int) returns void
language plpgsql security definer set search_path = '' as $$
declare
  r public.service_requests;
begin
  perform private.require_role('technician');
  r := private.lock_open_request(p_request_id);
  insert into public.request_parts (request_id, name, quantity) values (r.id, trim(p_name), p_quantity)
  on conflict (request_id, lower(name)) do update set quantity = request_parts.quantity + excluded.quantity;
  perform private.log(r.id, 'note', 'Part added', p_quantity || ' × ' || trim(p_name));
end;
$$;

-- Zero removes the part.
create function public.set_part_quantity(p_request_id text, p_part_id uuid, p_quantity int) returns void
language plpgsql security definer set search_path = '' as $$
declare
  r public.service_requests;
begin
  perform private.require_role('technician');
  r := private.lock_open_request(p_request_id);
  if p_quantity <= 0 then
    delete from public.request_parts where id = p_part_id and request_id = r.id;
  else
    update public.request_parts set quantity = p_quantity where id = p_part_id and request_id = r.id;
  end if;
end;
$$;

-- The console's "Parts hold" button.
create function public.hold_for_parts(p_request_id text) returns public.service_requests
language plpgsql security definer set search_path = '' as $$
declare
  r public.service_requests;
begin
  perform private.require_role('technician');
  r := private.lock_open_request(p_request_id);
  perform private.require_in_progress(r);
  update public.service_requests set status = 'parts_hold' where id = r.id returning * into r;
  perform private.log(r.id, 'status_change', 'Marked parts hold', 'Updated by ' || private.my_name() || '.');
  return r;
end;
$$;

-- The console's "Mark resolved" button.
create function public.resolve_job(p_request_id text) returns public.service_requests
language plpgsql security definer set search_path = '' as $$
declare
  r public.service_requests;
begin
  perform private.require_role('technician');
  r := private.lock_open_request(p_request_id);
  perform private.require_in_progress(r);
  perform private.require_checklist(r);
  update public.service_requests
  set status = 'resolved', resolved_at = now(), outcome = 'fixed'
  where id = r.id returning * into r;
  perform private.log(r.id, 'status_change', 'Marked resolved', 'Updated by ' || private.my_name() || '.');
  perform private.raise_invoice(r);
  return r;
end;
$$;

-- Closing the visit on the phone. A fix needs the checklist; a fix or "not a
-- fault" needs the customer's name; "needs parts" keeps the job open on hold.
-- Upload the after photos before calling this: closed jobs take no photos.
create function public.close_visit(
  p_request_id text,
  p_outcome public.visit_outcome,
  p_summary text,
  p_signed_by text default null
) returns public.service_requests
language plpgsql security definer set search_path = '' as $$
declare
  r public.service_requests;
  v_summary text := trim(coalesce(p_summary, ''));
  v_signed_by text := nullif(trim(coalesce(p_signed_by, '')), '');
begin
  perform private.require_role('technician');
  r := private.lock_open_request(p_request_id);
  perform private.require_in_progress(r);
  if v_summary = '' then
    raise exception 'Describe what was done.' using errcode = 'P0001';
  end if;
  if p_outcome = 'fixed' then
    perform private.require_checklist(r);
  end if;
  if p_outcome <> 'needs_parts' and v_signed_by is null then
    raise exception 'Add the customer''s name.' using errcode = 'P0001';
  end if;

  update public.service_requests
  set status = case when p_outcome = 'needs_parts' then 'parts_hold' else 'resolved' end::public.request_status,
      resolved_at = case when p_outcome <> 'needs_parts' then now() end,
      outcome = p_outcome,
      diagnosis = coalesce(diagnosis, v_summary),
      signed_off_by = v_signed_by
  where id = r.id returning * into r;

  perform private.log(
    r.id,
    case when p_outcome = 'needs_parts' then 'escalated' else 'status_change' end::public.activity_kind,
    case p_outcome
      when 'fixed' then 'Fixed on this visit'
      when 'needs_parts' then 'Needs parts — return visit'
      when 'not_a_fault' then 'Not a fault — advised customer'
    end,
    concat_ws(' ', v_summary, 'Signed off by ' || v_signed_by || '.',
      floor(extract(epoch from now() - r.started_at) / 60) || ' min on site.')
  );
  if r.status = 'resolved' then
    perform private.raise_invoice(r);
  end if;
  return r;
end;
$$;

-- Accounts ------------------------------------------------------------------

-- Dispatchers link a sign-up to a customer account or a technician.
create function public.set_user_role(
  p_user_id uuid,
  p_role public.user_role,
  p_customer_id uuid default null,
  p_technician_id uuid default null
) returns public.profiles
language plpgsql security definer set search_path = '' as $$
declare
  v public.profiles;
begin
  perform private.require_role('dispatcher');
  if p_user_id = auth.uid() then
    raise exception 'You can''t change your own role.' using errcode = '42501';
  end if;
  if p_role = 'technician' and p_technician_id is null then
    raise exception 'Choose the technician.' using errcode = 'P0001';
  end if;

  update public.profiles
  set role = p_role, customer_id = case when p_role = 'customer' then coalesce(p_customer_id, customer_id) end
  where id = p_user_id returning * into v;
  if not found then
    raise exception 'That user was not found.' using errcode = 'P0002';
  end if;

  update public.technicians set profile_id = null where profile_id = p_user_id;
  if p_role = 'technician' then
    update public.technicians set profile_id = p_user_id where id = p_technician_id;
    if not found then
      raise exception 'That technician was not found.' using errcode = 'P0002';
    end if;
  end if;
  return v;
end;
$$;

-- Signed-in users can call the actions above; the private helpers stay private.
revoke all on all functions in schema public from public, anon;
grant execute on all functions in schema public to authenticated, service_role;
revoke all on all functions in schema private from public;
