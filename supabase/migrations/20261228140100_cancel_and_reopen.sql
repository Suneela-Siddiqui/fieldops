-- PRACFIELD-76: cancelling a request, and reopening one that isn't fixed.

-- A request can be cancelled before anyone was assigned.
alter table public.service_requests drop constraint service_requests_check;
alter table public.service_requests add constraint service_requests_technician_check
  check (status in ('new', 'cancelled') or technician_id is not null);

-- As before, and cancelled requests are read-only too.
create or replace function private.lock_open_request(p_request_id text) returns public.service_requests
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
  if r.status = 'cancelled' then
    raise exception 'Request % was cancelled.', p_request_id using errcode = 'P0001';
  end if;
  return r;
end;
$$;

create or replace function private.can_upload_photo(p_path text) returns boolean
language sql stable security definer set search_path = '' as $$
  select private.can_see_request(split_part(p_path, '/', 1))
    and exists (
      select 1 from public.service_requests
      where id = split_part(p_path, '/', 1) and status not in ('resolved', 'cancelled')
    );
$$;

-- As before, but a return visit to a reopened request isn't billed again.
create or replace function private.raise_invoice(r public.service_requests) returns void
language plpgsql security definer set search_path = '' as $$
declare
  rates public.billing_rates;
  v_hours numeric;
  v_invoice uuid;
  v_subtotal numeric;
begin
  if exists (select 1 from public.invoices where request_id = r.id) then
    return;
  end if;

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

-- Customers can cancel until work starts, dispatch while the request is open.
create function public.cancel_request(p_request_id text, p_reason text) returns public.service_requests
language plpgsql security definer set search_path = '' as $$
declare
  r public.service_requests;
begin
  perform private.require_role('customer', 'dispatcher');
  r := private.lock_open_request(p_request_id);
  if not private.is_dispatcher() and (r.status not in ('new', 'assigned') or r.started_at is not null) then
    raise exception 'Work has already started. Contact us to cancel.' using errcode = 'P0001';
  end if;
  if trim(coalesce(p_reason, '')) = '' then
    raise exception 'Say why it is being cancelled.' using errcode = 'P0001';
  end if;
  update public.service_requests set status = 'cancelled', scheduled_for = null
  where id = r.id returning * into r;
  perform private.log(r.id, 'status_change', 'Cancelled by ' || private.my_name(), left(trim(p_reason), 500));
  return r;
end;
$$;

-- "Still not fixed": back to dispatch as a new visit, with a new SLA and an
-- empty checklist. What was found and fitted last time stays on record.
create function public.reopen_request(p_request_id text, p_reason text) returns public.service_requests
language plpgsql security definer set search_path = '' as $$
declare
  r public.service_requests;
begin
  perform private.require_role('customer', 'dispatcher');
  select * into r from public.service_requests where id = p_request_id for update;
  if not found or not private.can_see_request(p_request_id) then
    raise exception 'Request % was not found.', p_request_id using errcode = 'P0002';
  end if;
  if r.status <> 'resolved' then
    raise exception 'Only a resolved request can be reopened.' using errcode = 'P0001';
  end if;
  if not private.is_dispatcher() and r.resolved_at < now() - interval '30 days' then
    raise exception 'This was fixed over 30 days ago. Please raise a new request.' using errcode = 'P0001';
  end if;
  if trim(coalesce(p_reason, '')) = '' then
    raise exception 'Say what is still wrong.' using errcode = 'P0001';
  end if;
  delete from public.request_checks where request_id = r.id;
  update public.service_requests
  set status = 'new', technician_id = null, scheduled_for = null, started_at = null, resolved_at = null,
      outcome = null, signed_off_by = null, sla_due = now() + private.sla_window(priority)
  where id = r.id returning * into r;
  perform private.log(r.id, 'escalated', 'Reopened by ' || private.my_name(), left(trim(p_reason), 500));
  return r;
end;
$$;

revoke all on function public.cancel_request(text, text), public.reopen_request(text, text) from public, anon;
grant execute on function public.cancel_request(text, text), public.reopen_request(text, text)
  to authenticated, service_role;
