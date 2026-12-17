create schema if not exists private;
create or replace function private.has_user_block_between(p_conversation_id uuid, p_actor_id uuid)
returns boolean language sql stable security definer set search_path = '' as $$
  select exists (
    select 1 from public.user_blocks b
    where (b.blocker_id = p_actor_id and b.blocked_user_id in (
      select cm.user_id from public.conversation_members cm where cm.conversation_id = p_conversation_id and cm.user_id <> p_actor_id
    )) or (b.blocked_user_id = p_actor_id and b.blocker_id in (
      select cm.user_id from public.conversation_members cm where cm.conversation_id = p_conversation_id and cm.user_id <> p_actor_id
    ))
  );
$$;
grant usage on schema private to authenticated;
grant execute on function private.has_user_block_between(uuid,uuid) to authenticated;
drop policy if exists "Block list enforced for messages" on public.messages;
create policy "Block list enforced for messages" on public.messages as restrictive for insert to authenticated
with check (not private.has_user_block_between(conversation_id, auth.uid()));
drop policy if exists "Block list enforced for calls" on public.calls;
create policy "Block list enforced for calls" on public.calls as restrictive for insert to authenticated
with check (caller_id = auth.uid() and not exists (
  select 1 from public.user_blocks b where (b.blocker_id = auth.uid() and b.blocked_user_id = receiver_id) or (b.blocked_user_id = auth.uid() and b.blocker_id = receiver_id)
));
