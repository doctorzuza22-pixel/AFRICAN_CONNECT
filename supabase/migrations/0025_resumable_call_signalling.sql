-- African Connect: message idempotency + resumable call signalling
-- Safe on existing data: message client IDs and call SDP fields are nullable.
alter table public.messages
  add column if not exists client_message_id text;

do $$
begin
  if not exists (
    select 1 from pg_constraint
    where conname = 'messages_client_message_id_key'
      and conrelid = 'public.messages'::regclass
  ) then
    alter table public.messages
      add constraint messages_client_message_id_key unique (client_message_id);
  end if;
end
$$;

alter table public.calls
  add column if not exists offer jsonb,
  add column if not exists answer jsonb;

grant update (offer, answer) on table public.calls to authenticated;

create or replace function private.guard_call_signalling()
returns trigger
language plpgsql
security invoker
set search_path = ''
as $$
begin
  if new.offer is distinct from old.offer and auth.uid() is distinct from old.caller_id then
    raise exception 'Only the caller can update the call offer';
  end if;
  if new.answer is distinct from old.answer and auth.uid() is distinct from old.receiver_id then
    raise exception 'Only the receiver can update the call answer';
  end if;
  return new;
end;
$$;

drop trigger if exists guard_call_signalling on public.calls;
create trigger guard_call_signalling
before update on public.calls
for each row execute function private.guard_call_signalling();

notify pgrst, 'reload schema';
