-- African Connect 0.7.3: private chat file attachments (max 25 MiB).
-- Keep the existing message types working while adding a metadata-backed file type.
alter table public.messages
  add column if not exists file_path text,
  add column if not exists file_name text,
  add column if not exists file_size_bytes bigint,
  add column if not exists file_mime_type text;

alter table public.messages drop constraint if exists message_payload_valid;
alter table public.messages
  add constraint message_payload_valid check (
    (
      message_type = 'text'
      and body is not null
      and length(body) between 1 and 10000
      and audio_path is null
      and duration_seconds is null
      and file_path is null
      and file_name is null
      and file_size_bytes is null
      and file_mime_type is null
    )
    or (
      message_type = 'voice'
      and coalesce(body, '') = ''
      and audio_path is not null
      and duration_seconds between 1 and 300
      and file_path is null
      and file_name is null
      and file_size_bytes is null
      and file_mime_type is null
    )
    or (
      message_type = 'sticker'
      and body is not null
      and length(body) between 1 and 10000
      and audio_path is null
      and duration_seconds is null
      and file_path is null
      and file_name is null
      and file_size_bytes is null
      and file_mime_type is null
    )
    or (
      message_type = 'file'
      and body is null
      and audio_path is null
      and duration_seconds is null
      and file_path is not null
      and file_name is not null
      and file_size_bytes between 1 and 26214400
      and file_mime_type is not null
    )
  );

-- Private bucket: no public URLs, no MIME allowlist so any file type is accepted.
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('chat-files', 'chat-files', false, 26214400, null)
on conflict (id) do update
set public = false,
    file_size_limit = 26214400,
    allowed_mime_types = null;

alter table storage.objects enable row level security;

-- Explicit function and schema grants prevent the EXECUTE/USAGE failure
-- that previously blocked authenticated chat operations.
grant usage on schema private to authenticated;
grant execute on function private.is_conversation_member(uuid, uuid) to authenticated;
grant execute on function public.is_conversation_member(uuid, uuid) to authenticated;
grant select, insert, delete on table storage.objects to authenticated;

drop policy if exists "Conversation members read chat files" on storage.objects;
create policy "Conversation members read chat files"
on storage.objects for select to authenticated
using (
  bucket_id = 'chat-files'
  and private.is_conversation_member(((storage.foldername(name))[1])::uuid)
);

drop policy if exists "Conversation members upload own chat files" on storage.objects;
create policy "Conversation members upload own chat files"
on storage.objects for insert to authenticated
with check (
  bucket_id = 'chat-files'
  and private.is_conversation_member(((storage.foldername(name))[1])::uuid)
  and (storage.foldername(name))[2] = (select auth.uid())::text
);

drop policy if exists "Owners delete own chat files" on storage.objects;
create policy "Owners delete own chat files"
on storage.objects for delete to authenticated
using (
  bucket_id = 'chat-files'
  and private.is_conversation_member(((storage.foldername(name))[1])::uuid)
  and (storage.foldername(name))[2] = (select auth.uid())::text
);

notify pgrst, 'reload schema';
