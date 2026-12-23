-- PRACFIELD-69: private photo storage and live updates.

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('request-photos', 'request-photos', false, 10485760,
  array['image/jpeg', 'image/png', 'image/webp', 'image/heic']);

-- Photos are stored as "<request id>/<file>", e.g. "SR-4821/9f1c.jpg".
create function private.can_upload_photo(p_path text) returns boolean
language sql stable security definer set search_path = '' as $$
  select private.can_see_request(split_part(p_path, '/', 1))
    and exists (
      select 1 from public.service_requests
      where id = split_part(p_path, '/', 1) and status <> 'resolved'
    );
$$;
revoke all on function private.can_upload_photo(text) from public;
grant execute on function private.can_upload_photo(text) to authenticated;

create policy "read request photos" on storage.objects for select to authenticated
  using (bucket_id = 'request-photos' and private.can_see_request(split_part(name, '/', 1)));

create policy "upload request photos" on storage.objects for insert to authenticated
  with check (bucket_id = 'request-photos' and private.can_upload_photo(name));

-- Called after the upload, to list the photo on the request.
create function public.add_attachment(
  p_request_id text,
  p_storage_path text,
  p_file_name text,
  p_caption text default ''
) returns public.attachments
language plpgsql security definer set search_path = '' as $$
declare
  r public.service_requests;
  a public.attachments;
begin
  perform private.require_role('dispatcher', 'customer', 'technician');
  r := private.lock_open_request(p_request_id);
  if split_part(p_storage_path, '/', 1) <> r.id or not exists (
    select 1 from storage.objects
    where bucket_id = 'request-photos' and name = p_storage_path and owner_id = auth.uid()::text
  ) then
    raise exception 'Upload the photo first.' using errcode = 'P0001';
  end if;

  insert into public.attachments (request_id, storage_path, file_name, caption, uploaded_by)
  values (r.id, p_storage_path, p_file_name, coalesce(p_caption, ''), auth.uid())
  returning * into a;
  perform private.log(r.id, 'note', 'Photo added', private.my_name() || ' added ' || p_file_name || '.');
  return a;
end;
$$;
revoke all on function public.add_attachment(text, text, text, text) from public, anon;
grant execute on function public.add_attachment(text, text, text, text) to authenticated, service_role;

-- Live updates follow the same read policies as the tables.
alter publication supabase_realtime add table
  public.service_requests, public.activity, public.attachments, public.request_checks, public.request_parts;
