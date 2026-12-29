-- African Connect 0.7.3: file message metadata and explicit function grants.
-- The chat-files bucket and Storage object policies are configured through
-- Supabase Dashboard > Storage because storage.objects/storage.buckets are
-- owned by supabase_storage_admin in the hosted project. RLS is already on.

alter table public.messages
  add column if not exists file_path text,
  add column if not exists file_name text,
  add column if not exists file_size_bytes bigint,
  add column if not exists file_mime_type text;

alter table public.messages drop constraint if exists message_payload_valid;
alter table public.messages
  add constraint message_payload_valid check (
    (
      message_type = 'text' and body is not null
      and length(body) between 1 and 10000
      and audio_path is null and duration_seconds is null
      and file_path is null and file_name is null
      and file_size_bytes is null and file_mime_type is null
    )
    or (
      message_type = 'voice' and coalesce(body, '') = ''
      and audio_path is not null and duration_seconds between 1 and 300
      and file_path is null and file_name is null
      and file_size_bytes is null and file_mime_type is null
    )
    or (
      message_type = 'sticker' and body is not null
      and length(body) between 1 and 10000
      and audio_path is null and duration_seconds is null
      and file_path is null and file_name is null
      and file_size_bytes is null and file_mime_type is null
    )
    or (
      message_type = 'file' and body is null
      and audio_path is null and duration_seconds is null
      and file_path is not null and file_name is not null
      and file_size_bytes between 1 and 26214400
      and file_mime_type is not null
    )
  );

-- Prevent the previous permission regression for authenticated chat clients.
grant usage on schema private to authenticated;
grant execute on function private.is_conversation_member(uuid, uuid) to authenticated;
grant execute on function public.is_conversation_member(uuid, uuid) to authenticated;

notify pgrst, 'reload schema';
