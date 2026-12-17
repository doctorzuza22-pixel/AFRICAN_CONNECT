-- Phase 2: group chat read state and voice notes.
alter table public.messages
  add column if not exists message_type text not null default 'text',
  add column if not exists audio_path text,
  add column if not exists duration_seconds integer;

alter table public.messages alter column body drop not null;
alter table public.messages drop constraint if exists message_body_length;
alter table public.messages
  add constraint message_payload_valid check (
    (message_type = 'text' and body is not null and length(body) between 1 and 10000 and audio_path is null and duration_seconds is null)
    or
    (message_type = 'voice' and coalesce(body, '') = '' and audio_path is not null and duration_seconds between 1 and 300)
  );

create index if not exists messages_conversation_type_created_idx
  on public.messages(conversation_id, message_type, created_at desc);

-- Members may update only their own last_read_at marker.
drop policy if exists "users update own conversation read marker" on public.conversation_members;
create policy "users update own conversation read marker"
  on public.conversation_members for update to authenticated
  using (user_id = (select auth.uid()))
  with check (user_id = (select auth.uid()));
grant update on public.conversation_members to authenticated;

-- Voice notes are private; every read/write is checked against conversation membership.
insert into storage.buckets(id, name, public, file_size_limit, allowed_mime_types)
values ('voice-notes', 'voice-notes', false, 15728640,
        array['audio/mp4','audio/m4a','audio/aac','audio/mpeg','audio/wav','audio/x-m4a'])
on conflict (id) do update
set public = false, file_size_limit = 15728640,
    allowed_mime_types = excluded.allowed_mime_types;

drop policy if exists "conversation members read voice notes" on storage.objects;
create policy "conversation members read voice notes"
  on storage.objects for select to authenticated
  using (
    bucket_id = 'voice-notes'
    and private.is_conversation_member((storage.foldername(name))[1]::uuid)
  );

drop policy if exists "conversation members upload voice notes" on storage.objects;
create policy "conversation members upload voice notes"
  on storage.objects for insert to authenticated
  with check (
    bucket_id = 'voice-notes'
    and private.is_conversation_member((storage.foldername(name))[1]::uuid)
    and (storage.foldername(name))[2] = (select auth.uid())::text
  );

drop policy if exists "owners delete own voice notes" on storage.objects;
create policy "owners delete own voice notes"
  on storage.objects for delete to authenticated
  using (
    bucket_id = 'voice-notes'
    and (storage.foldername(name))[2] = (select auth.uid())::text
  );
