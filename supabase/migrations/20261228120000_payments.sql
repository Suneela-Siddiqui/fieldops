-- PRACFIELD-75: paying an invoice by bank transfer.
--
--   due -> the customer reports a transfer -> dispatch finds it in the bank -> paid
--                                          -> or sends it back with a reason -> due

alter table public.invoices
  -- What the customer wrote on their latest transfer.
  add column payment_reference text not null default '',
  add column payment_reported_at timestamptz,
  -- Why dispatch sent the last report back; empty when it didn't.
  add column payment_problem text not null default '';

-- The account customers pay into. One row, or none until dispatch adds it.
create table public.payment_details (
  id boolean primary key default true check (id),
  account_name text not null check (length(trim(account_name)) > 0),
  bank_name text not null default '',
  account_number text not null check (length(trim(account_number)) > 0),
  instructions text not null default '',
  updated_at timestamptz not null default now()
);
alter table public.payment_details enable row level security;
revoke all on public.payment_details from anon, authenticated;
grant select on public.payment_details to authenticated;
grant all on public.payment_details to service_role;

-- Technicians don't see billing.
create policy "read payment details" on public.payment_details for select to authenticated
  using ((select private.my_role()) in ('dispatcher', 'customer'));
grant execute on function private.my_role() to authenticated;

create function public.set_payment_details(
  p_account_name text, p_bank_name text, p_account_number text, p_instructions text default ''
) returns public.payment_details
language plpgsql security definer set search_path = '' as $$
declare
  v public.payment_details;
begin
  perform private.require_role('dispatcher');
  if trim(coalesce(p_account_name, '')) = '' or trim(coalesce(p_account_number, '')) = '' then
    raise exception 'Enter the account name and number.' using errcode = 'P0001';
  end if;
  insert into public.payment_details (account_name, bank_name, account_number, instructions)
  values (trim(p_account_name), trim(coalesce(p_bank_name, '')), trim(p_account_number), trim(coalesce(p_instructions, '')))
  on conflict (id) do update
  set account_name = excluded.account_name, bank_name = excluded.bank_name,
      account_number = excluded.account_number, instructions = excluded.instructions, updated_at = now()
  returning * into v;
  return v;
end;
$$;

-- An unpaid invoice the caller may see, locked for a change.
create function private.lock_unpaid_invoice(p_invoice_id uuid) returns public.invoices
language plpgsql security definer set search_path = '' as $$
declare
  v public.invoices;
begin
  select * into v from public.invoices where id = p_invoice_id for update;
  if not found or not private.can_see_request(v.request_id) then
    raise exception 'That invoice was not found.' using errcode = 'P0002';
  end if;
  if v.paid_at is not null then
    raise exception 'Invoice % is already paid.', v.number using errcode = 'P0001';
  end if;
  return v;
end;
$$;

-- Customers could mark their own invoice paid. Now only dispatch can.
drop function public.pay_invoice(uuid);

create function public.report_payment(p_invoice_id uuid, p_reference text) returns public.invoices
language plpgsql security definer set search_path = '' as $$
declare
  v public.invoices;
begin
  perform private.require_role('customer');
  v := private.lock_unpaid_invoice(p_invoice_id);
  if v.payment_reported_at is not null then
    raise exception 'This payment is already being checked.' using errcode = 'P0001';
  end if;
  if trim(coalesce(p_reference, '')) = '' then
    raise exception 'Enter the reference from your transfer.' using errcode = 'P0001';
  end if;
  update public.invoices
  set payment_reference = left(trim(p_reference), 100), payment_reported_at = now(), payment_problem = ''
  where id = v.id returning * into v;
  return v;
end;
$$;

-- Works without a report too, for customers who pay without telling the app.
create function public.confirm_payment(p_invoice_id uuid) returns public.invoices
language plpgsql security definer set search_path = '' as $$
declare
  v public.invoices;
begin
  perform private.require_role('dispatcher');
  v := private.lock_unpaid_invoice(p_invoice_id);
  update public.invoices set paid_at = now(), payment_problem = ''
  where id = v.id returning * into v;
  return v;
end;
$$;

create function public.reject_payment(p_invoice_id uuid, p_reason text) returns public.invoices
language plpgsql security definer set search_path = '' as $$
declare
  v public.invoices;
begin
  perform private.require_role('dispatcher');
  v := private.lock_unpaid_invoice(p_invoice_id);
  if v.payment_reported_at is null then
    raise exception 'The customer has not reported a payment.' using errcode = 'P0001';
  end if;
  if trim(coalesce(p_reason, '')) = '' then
    raise exception 'Tell the customer what is wrong.' using errcode = 'P0001';
  end if;
  update public.invoices set payment_reported_at = null, payment_problem = left(trim(p_reason), 500)
  where id = v.id returning * into v;
  return v;
end;
$$;

revoke all on function private.lock_unpaid_invoice(uuid) from public;
revoke all on function
  public.set_payment_details(text, text, text, text), public.report_payment(uuid, text),
  public.confirm_payment(uuid), public.reject_payment(uuid, text)
  from public, anon;
grant execute on function
  public.set_payment_details(text, text, text, text), public.report_payment(uuid, text),
  public.confirm_payment(uuid), public.reject_payment(uuid, text)
  to authenticated, service_role;

alter publication supabase_realtime add table public.invoices;
