-- PRACFIELD-71: new customers name their company when they sign up. It only
-- names their own new account; joining an existing customer stays with dispatch.

alter table public.profiles add column company_name text not null default '';

create or replace function private.handle_new_user() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  insert into public.profiles (id, full_name, phone, company_name)
  values (
    new.id,
    coalesce(nullif(trim(new.raw_user_meta_data ->> 'full_name'), ''), split_part(coalesce(new.email, ''), '@', 1)),
    coalesce(new.raw_user_meta_data ->> 'phone', ''),
    trim(coalesce(new.raw_user_meta_data ->> 'company', ''))
  );
  return new;
end;
$$;

create or replace function private.ensure_my_customer() returns uuid
language plpgsql security definer set search_path = '' as $$
declare
  me public.profiles;
  v_customer uuid;
begin
  select * into me from public.profiles where id = auth.uid() for update;
  v_customer := me.customer_id;
  if v_customer is null then
    insert into public.customers (name)
    values (coalesce(nullif(me.company_name, ''), nullif(trim(me.full_name), ''), 'New customer'))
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
