-- PRACFIELD-78: dispatch adds engineers and customers from the app. Each one
-- has an email; when somebody confirms an account with that email, it becomes
-- that engineer's or customer contact's login.

-- Which email an engineer signs up with. Kept off `technicians`, which
-- customers can read for the engineer coming to them.
create table public.technician_logins (
  technician_id uuid primary key references public.technicians (id) on delete cascade,
  email text not null unique check (email = lower(trim(email)))
);
alter table public.technician_logins enable row level security;
revoke all on public.technician_logins from anon, authenticated;
grant select on public.technician_logins to authenticated;
grant all on public.technician_logins to service_role;
create policy "dispatchers read logins" on public.technician_logins for select to authenticated
  using ((select private.is_dispatcher()));

insert into public.technician_logins (technician_id, email)
select t.id, lower(u.email) from public.technicians t join auth.users u on u.id = t.profile_id
where u.email is not null;

-- Gives a confirmed account its place, once. Accounts that already belong to a
-- customer, an engineer or dispatch are left alone.
create function private.link_login(p_email text) returns void
language plpgsql security definer set search_path = '' as $$
declare
  v_email text := lower(trim(p_email));
  v_user uuid;
  t public.technicians;
  c public.contacts;
begin
  select p.id into v_user
  from auth.users u join public.profiles p on p.id = u.id
  where lower(u.email) = v_email and u.email_confirmed_at is not null
    and p.role = 'customer' and p.customer_id is null
  limit 1 for update of p;
  if not found then
    return;
  end if;

  update public.technicians set profile_id = v_user
  where profile_id is null
    and id = (select technician_id from public.technician_logins where email = v_email)
  returning * into t;
  if found then
    update public.profiles set role = 'technician', full_name = t.name, phone = coalesce(nullif(phone, ''), t.phone)
    where id = v_user;
    return;
  end if;

  select * into c from public.contacts
  where lower(trim(email)) = v_email and profile_id is null
  order by id limit 1 for update;
  if found then
    update public.contacts set profile_id = v_user where id = c.id;
    update public.profiles set customer_id = c.customer_id where id = v_user;
  end if;
end;
$$;

-- Runs after on_auth_user_created has made the profile (triggers fire by name).
create function private.link_confirmed_user() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  if new.email is not null and new.email_confirmed_at is not null then
    perform private.link_login(new.email);
  end if;
  return new;
end;
$$;
create trigger zz_link_confirmed_user
  after insert or update of email, email_confirmed_at on auth.users
  for each row execute function private.link_confirmed_user();

-- One email, one person.
create function private.check_new_email(p_email text) returns void
language plpgsql security definer set search_path = '' as $$
declare
  v_owner text;
begin
  if p_email !~ '^[^@\s]+@[^@\s]+\.[^@\s]{2,}$' then
    raise exception 'Enter a valid email.' using errcode = 'P0001';
  end if;
  select name into v_owner from (
    select t.name from public.technician_logins l join public.technicians t on t.id = l.technician_id
    where l.email = p_email
    union all
    select c.name from public.contacts c where lower(trim(c.email)) = p_email
    union all
    select p.full_name from auth.users u join public.profiles p on p.id = u.id
    where lower(u.email) = p_email and (p.role <> 'customer' or p.customer_id is not null)
  ) used limit 1;
  if found then
    raise exception 'That email already belongs to %.', coalesce(nullif(v_owner, ''), 'someone else')
      using errcode = 'P0001';
  end if;
end;
$$;

-- "Joseph Okafor" is "J. Okafor", or "Jo. Okafor" when that is taken.
create function private.short_name(p_name text, p_except uuid) returns text
language plpgsql stable security definer set search_path = '' as $$
declare
  v_first text := split_part(p_name, ' ', 1);
  v_last text := nullif(regexp_replace(p_name, '^\S+\s*', ''), '');
  v_short text;
begin
  for i in 1..length(v_first) loop
    v_short := case when v_last is null then v_first else left(v_first, i) || '. ' || v_last end;
    exit when not exists (
      select 1 from public.technicians where short_name = v_short and id is distinct from p_except);
    v_short := null;
  end loop;
  if v_short is null then
    raise exception 'There is already an engineer called %.', p_name using errcode = 'P0001';
  end if;
  return v_short;
end;
$$;

-- Adds an engineer, or edits one when p_id is given. The email can change
-- until the engineer has signed up with it.
create function public.save_technician(
  p_name text, p_email text, p_phone text default '', p_skills text[] default '{}', p_note text default '',
  p_id uuid default null
) returns public.technicians
language plpgsql security definer set search_path = '' as $$
declare
  t public.technicians;
  v_name text := regexp_replace(trim(coalesce(p_name, '')), '\s+', ' ', 'g');
  v_email text := lower(trim(coalesce(p_email, '')));
  v_skills text[] := array(select distinct trim(s) from unnest(p_skills) s where trim(s) <> '' order by 1);
  v_number int;
begin
  perform private.require_role('dispatcher');
  if v_name = '' then
    raise exception 'Enter the engineer''s name.' using errcode = 'P0001';
  end if;
  -- One at a time, so two new engineers can't get the same number.
  perform pg_advisory_xact_lock(hashtext('save_technician'));

  if p_id is null then
    perform private.check_new_email(v_email);
    select coalesce(max(substring(engineer_id from 5)::int), 1000) + 1 into v_number from public.technicians;
    insert into public.technicians (engineer_id, name, short_name, skills, phone, availability_note)
    values ('ENG-' || v_number, v_name, private.short_name(v_name, null), v_skills,
      trim(coalesce(p_phone, '')), trim(coalesce(p_note, '')))
    returning * into t;
  else
    select * into t from public.technicians where id = p_id for update;
    if not found then
      raise exception 'That engineer was not found.' using errcode = 'P0002';
    end if;
    update public.technicians
    set name = v_name, short_name = case when name = v_name then short_name else private.short_name(v_name, p_id) end,
        skills = v_skills, phone = trim(coalesce(p_phone, '')), availability_note = trim(coalesce(p_note, ''))
    where id = p_id returning * into t;
    update public.profiles set full_name = v_name where id = t.profile_id;
  end if;

  if t.profile_id is null
    and not exists (select 1 from public.technician_logins where technician_id = t.id and email = v_email) then
    if p_id is not null then
      perform private.check_new_email(v_email);
    end if;
    insert into public.technician_logins (technician_id, email) values (t.id, v_email)
    on conflict (technician_id) do update set email = excluded.email;
    perform private.link_login(v_email);
    select * into t from public.technicians where id = t.id;
  end if;
  return t;
end;
$$;

create function private.check_customer_name(p_name text, p_except uuid) returns text
language plpgsql stable security definer set search_path = '' as $$
declare
  v_name text := trim(coalesce(p_name, ''));
begin
  if v_name = '' then
    raise exception 'Enter the company''s name.' using errcode = 'P0001';
  end if;
  if exists (select 1 from public.customers where lower(name) = lower(v_name) and id is distinct from p_except) then
    raise exception 'You already have a customer called %.', v_name using errcode = 'P0001';
  end if;
  return v_name;
end;
$$;

-- Adds a person at a customer, or edits one when p_id is given. The email is
-- optional: without one they can't sign in, and dispatch raises requests.
create function public.save_contact(
  p_customer_id uuid, p_name text, p_job_title text default '', p_phone text default '', p_email text default '',
  p_id uuid default null
) returns public.contacts
language plpgsql security definer set search_path = '' as $$
declare
  c public.contacts;
  v_name text := trim(coalesce(p_name, ''));
  v_email text := lower(trim(coalesce(p_email, '')));
begin
  perform private.require_role('dispatcher');
  if v_name = '' then
    raise exception 'Enter the contact''s name.' using errcode = 'P0001';
  end if;
  if p_id is not null then
    select * into c from public.contacts where id = p_id and customer_id = p_customer_id for update;
    if not found then
      raise exception 'That contact was not found.' using errcode = 'P0002';
    end if;
  elsif not exists (select 1 from public.customers where id = p_customer_id) then
    raise exception 'That customer was not found.' using errcode = 'P0002';
  end if;
  if v_email <> '' and v_email <> lower(trim(coalesce(c.email, ''))) then
    perform private.check_new_email(v_email);
  end if;

  if p_id is null then
    insert into public.contacts (customer_id, name, job_title, phone, email)
    values (p_customer_id, v_name, trim(coalesce(p_job_title, '')), trim(coalesce(p_phone, '')), v_email)
    returning * into c;
  else
    update public.contacts
    set name = v_name, job_title = trim(coalesce(p_job_title, '')), phone = trim(coalesce(p_phone, '')), email = v_email
    where id = p_id returning * into c;
  end if;
  if c.profile_id is null and v_email <> '' then
    perform private.link_login(v_email);
    select * into c from public.contacts where id = c.id;
  end if;
  return c;
end;
$$;

-- A new customer comes with its first contact, because requests need one.
create function public.add_customer(
  p_name text, p_contact_name text, p_job_title text default '', p_phone text default '', p_email text default ''
) returns public.customers
language plpgsql security definer set search_path = '' as $$
declare
  v public.customers;
begin
  perform private.require_role('dispatcher');
  insert into public.customers (name) values (private.check_customer_name(p_name, null)) returning * into v;
  perform public.save_contact(v.id, p_contact_name, p_job_title, p_phone, p_email);
  return v;
end;
$$;

create function public.rename_customer(p_id uuid, p_name text) returns public.customers
language plpgsql security definer set search_path = '' as $$
declare
  v public.customers;
begin
  perform private.require_role('dispatcher');
  update public.customers set name = private.check_customer_name(p_name, p_id) where id = p_id returning * into v;
  if not found then
    raise exception 'That customer was not found.' using errcode = 'P0002';
  end if;
  return v;
end;
$$;

revoke all on function
  private.link_login(text), private.link_confirmed_user(), private.check_new_email(text),
  private.short_name(text, uuid), private.check_customer_name(text, uuid) from public;
revoke all on function
  public.save_technician(text, text, text, text[], text, uuid),
  public.save_contact(uuid, text, text, text, text, uuid),
  public.add_customer(text, text, text, text, text), public.rename_customer(uuid, text) from public, anon;
grant execute on function
  public.save_technician(text, text, text, text[], text, uuid),
  public.save_contact(uuid, text, text, text, text, uuid),
  public.add_customer(text, text, text, text, text), public.rename_customer(uuid, text) to authenticated, service_role;
