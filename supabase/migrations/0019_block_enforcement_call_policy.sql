create or replace function private.has_user_block_between_users(p_user_a uuid, p_user_b uuid)
returns boolean language sql stable security definer set search_path = '' as $$
  select exists (select 1 from public.user_blocks b
    where (b.blocker_id = p_user_a and b.blocked_user_id = p_user_b)
       or (b.blocker_id = p_user_b and b.blocked_user_id = p_user_a));
$$;
grant execute on function private.has_user_block_between_users(uuid,uuid) to authenticated;
drop policy if exists "Block list enforced for calls" on public.calls;
create policy "Block list enforced for calls" on public.calls as restrictive for insert to authenticated
with check (caller_id = auth.uid() and not private.has_user_block_between_users(caller_id, receiver_id));
