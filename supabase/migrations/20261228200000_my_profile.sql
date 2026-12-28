-- PRACFIELD-79: people change their own name and phone. The customer's contact
-- card and the engineer's entry change with them, so calls reach the new number.
create function public.update_my_profile(p_name text, p_phone text default '') returns void
language plpgsql security definer set search_path = '' as $$
declare
  v_name text := regexp_replace(trim(coalesce(p_name, '')), '\s+', ' ', 'g');
  v_phone text := trim(coalesce(p_phone, ''));
begin
  if v_name = '' then
    raise exception 'Enter your name.' using errcode = 'P0001';
  end if;
  update public.profiles set full_name = v_name, phone = v_phone where id = auth.uid();
  if not found then
    raise exception 'Sign in first.' using errcode = '42501';
  end if;
  update public.contacts set name = v_name, phone = v_phone where profile_id = auth.uid();
  update public.technicians
  set name = v_name, phone = v_phone,
      short_name = case when name = v_name then short_name else private.short_name(v_name, id) end
  where profile_id = auth.uid();
end;
$$;
revoke all on function public.update_my_profile(text, text) from public, anon;
grant execute on function public.update_my_profile(text, text) to authenticated, service_role;
