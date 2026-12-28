-- PRACFIELD-80: tells people what is new. Triggers write these, so every way
-- of changing a request or an invoice is covered.
create table public.notifications (
  id bigint generated always as identity primary key,
  profile_id uuid not null references public.profiles (id) on delete cascade,
  request_id text not null references public.service_requests (id) on delete cascade,
  -- Opens the invoice rather than the request.
  about_invoice boolean not null default false,
  title text not null,
  body text not null default '',
  -- A booked visit; the app shows it in the reader's own time zone.
  visit_at timestamptz,
  created_at timestamptz not null default now(),
  read_at timestamptz
);
create index on public.notifications (profile_id, id desc);
create index on public.notifications (request_id);
alter table public.notifications enable row level security;
revoke all on public.notifications from anon, authenticated;
grant select on public.notifications to authenticated;
grant all on public.notifications to service_role;
create policy "read own notifications" on public.notifications for select to authenticated
  using (profile_id = (select auth.uid()));

-- Tells one side of a request, except whoever made the change. [p_technician]
-- names an engineer, otherwise p_role is 'dispatcher' or 'customer'.
create function private.notify(
  p_request public.service_requests, p_role public.user_role, p_title text, p_body text,
  p_invoice boolean default false, p_visit timestamptz default null, p_technician uuid default null
) returns void
language sql security definer set search_path = '' as $$
  insert into public.notifications (profile_id, request_id, about_invoice, title, body, visit_at)
  select p.id, p_request.id, p_invoice, p_title, p_body, p_visit
  from public.profiles p
  where p.id <> auth.uid() -- nobody, when a script makes the change
    and p.role = p_role
    and case p_role
      when 'dispatcher' then true
      when 'customer' then p.customer_id = p_request.customer_id
      else p.id = (select profile_id from public.technicians where id = p_technician)
    end;
$$;

create function private.notify_request() returns trigger
language plpgsql security definer set search_path = '' as $$
declare
  v_name text;
begin
  if tg_op = 'INSERT' then
    select name into v_name from public.customers where id = new.customer_id;
    perform private.notify(new, 'dispatcher', 'New request from ' || v_name, new.title);
    perform private.notify(new, 'customer', 'New request raised', new.title);
    return new;
  end if;

  if new.technician_id is distinct from old.technician_id and new.technician_id is not null then
    select name into v_name from public.technicians where id = new.technician_id;
    perform private.notify(new, 'technician', 'New job for you', new.title, p_technician => new.technician_id);
    perform private.notify(new, 'customer', 'Engineer assigned', v_name || ' will look after "' || new.title || '".');
    if old.technician_id is not null then
      perform private.notify(new, 'technician', 'Job given to another engineer', new.title,
        p_technician => old.technician_id);
    end if;
  end if;

  if new.scheduled_for is distinct from old.scheduled_for and new.scheduled_for is not null then
    v_name := case when old.scheduled_for is null then 'Visit booked' else 'Visit time changed' end;
    perform private.notify(new, 'technician', v_name, new.title, false, new.scheduled_for, new.technician_id);
    perform private.notify(new, 'customer', v_name, new.title, false, new.scheduled_for);
  end if;

  if new.status is distinct from old.status then
    if new.status = 'parts_hold' then
      perform private.notify(new, 'dispatcher', 'Needs parts and a return visit', new.title);
      perform private.notify(new, 'customer', 'Waiting for parts', new.title);
    elsif new.status = 'resolved' then
      perform private.notify(new, 'customer', 'Job done', coalesce(new.work_summary, new.title));
    elsif new.status = 'cancelled' then
      perform private.notify(new, 'dispatcher', 'Request cancelled', new.title);
      perform private.notify(new, 'customer', 'Request cancelled', new.title);
      perform private.notify(new, 'technician', 'Job cancelled', new.title, p_technician => new.technician_id);
    elsif old.status = 'resolved' then
      perform private.notify(new, 'dispatcher', 'Still not fixed', new.title);
      perform private.notify(new, 'customer', 'Request reopened', new.title);
    end if;
  end if;
  return new;
end;
$$;
create trigger notify_people after insert or update on public.service_requests
  for each row execute function private.notify_request();

create function private.notify_invoice() returns trigger
language plpgsql security definer set search_path = '' as $$
declare
  r public.service_requests;
begin
  select * into r from public.service_requests where id = new.request_id;
  if tg_op = 'INSERT' then
    perform private.notify(r, 'customer', 'Invoice ready', new.number || ' for "' || r.title || '".', true);
  elsif new.paid_at is not null and old.paid_at is null then
    perform private.notify(r, 'customer', 'Payment confirmed', new.number || ' is paid. Thank you.', true);
  elsif new.payment_reported_at is not null and old.payment_reported_at is null then
    perform private.notify(r, 'dispatcher', 'Payment to confirm',
      new.number || ', reference ' || new.payment_reference || '.', true);
  elsif new.payment_reported_at is null and old.payment_reported_at is not null then
    perform private.notify(r, 'customer', 'Payment not received', new.number || ': ' || new.payment_problem, true);
  end if;
  return new;
end;
$$;
create trigger notify_people after insert or update on public.invoices
  for each row execute function private.notify_invoice();

-- Somebody's note is for the other two sides.
create function private.notify_note() returns trigger
language plpgsql security definer set search_path = '' as $$
declare
  r public.service_requests;
begin
  select * into r from public.service_requests where id = new.request_id;
  perform private.notify(r, 'dispatcher', 'New note on ' || r.id, new.body);
  perform private.notify(r, 'customer', 'New note on ' || r.id, new.body);
  perform private.notify(r, 'technician', 'New note on ' || r.id, new.body, p_technician => r.technician_id);
  return new;
end;
$$;
create trigger notify_people after insert on public.activity
  for each row when (new.kind = 'note' and new.title like '% note added')
  execute function private.notify_note();

-- Marks some of my notifications read, or all of them.
create function public.mark_notifications_read(p_ids bigint[] default null) returns void
language sql security definer set search_path = '' as $$
  update public.notifications set read_at = now()
  where profile_id = auth.uid() and read_at is null and (p_ids is null or id = any (p_ids));
$$;

revoke all on function
  private.notify(public.service_requests, public.user_role, text, text, boolean, timestamptz, uuid),
  private.notify_request(), private.notify_invoice(), private.notify_note() from public;
revoke all on function public.mark_notifications_read(bigint[]) from public, anon;
grant execute on function public.mark_notifications_read(bigint[]) to authenticated, service_role;

alter publication supabase_realtime add table public.notifications;
