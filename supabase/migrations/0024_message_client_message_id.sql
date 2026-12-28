-- African Connect: idempotent message sends and offline retry support
-- Existing rows remain valid because the new client id is nullable.
alter table public.messages
  add column if not exists client_message_id text;

do $$
begin
  if not exists (
    select 1
    from pg_constraint
    where conname = 'messages_client_message_id_key'
      and conrelid = 'public.messages'::regclass
  ) then
    alter table public.messages
      add constraint messages_client_message_id_key unique (client_message_id);
  end if;
end
$$;

-- Refresh PostgREST so the mobile app sees the new column immediately.
notify pgrst, 'reload schema';
