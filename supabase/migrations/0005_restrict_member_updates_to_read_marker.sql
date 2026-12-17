-- Restrict member updates to the read marker only; prevent role/membership escalation.
revoke update on public.conversation_members from authenticated;
grant update (last_read_at) on public.conversation_members to authenticated;
