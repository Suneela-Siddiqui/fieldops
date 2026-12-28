-- PRACFIELD-77: every visit ends with an outcome, what was done and, once the
-- work is over, the customer's name. The console's one-tap buttons are gone.
drop function public.resolve_job(text);
drop function public.hold_for_parts(text);

-- What the engineer did on the latest visit, for the customer to read.
alter table public.service_requests add column work_summary text;

-- As before, and keeps the summary.
create or replace function public.close_visit(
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
      work_summary = v_summary,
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

-- As before, and clears the summary; the timeline still has it.
create or replace function public.reopen_request(p_request_id text, p_reason text) returns public.service_requests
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
      outcome = null, work_summary = null, signed_off_by = null, sla_due = now() + private.sla_window(priority)
  where id = r.id returning * into r;
  perform private.log(r.id, 'escalated', 'Reopened by ' || private.my_name(), left(trim(p_reason), 500));
  return r;
end;
$$;
