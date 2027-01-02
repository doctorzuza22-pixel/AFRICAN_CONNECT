-- Reduce the public SECURITY DEFINER RPC surface and pin safe search paths.
-- RLS policies call the private helpers directly; the app does not call these public wrappers.

alter function public.create_business_listing(text,text,text,text,text,text,text,text,text) set search_path = '';
alter function public.create_community(text,text,text,text,text,text,text,text) set search_path = '';
alter function public.join_community(uuid) set search_path = '';
alter function public.leave_community(uuid) set search_path = '';
alter function public.pin_community_announcement(uuid,text) set search_path = '';
alter function public.remove_community_member(uuid,uuid) set search_path = '';
alter function public.review_community_request(uuid,uuid,boolean) set search_path = '';

drop policy if exists "Admins can read community reports" on public.community_reports;
create policy "Admins can read community reports"
on public.community_reports
for select
to authenticated
using (private.is_community_admin(community_id, (select auth.uid())));

drop policy if exists "Members can read messages" on public.messages;
create policy "Members can read messages"
on public.messages
for select
to authenticated
using (
  private.is_conversation_member(conversation_id, (select auth.uid()))
  and (
    not exists (
      select 1 from public.communities c
      where c.conversation_id = messages.conversation_id
    )
    or exists (
      select 1
      from public.communities c
      join public.community_members cm on cm.community_id = c.id
      where c.conversation_id = messages.conversation_id
        and cm.user_id = (select auth.uid())
        and cm.status = 'active'
    )
  )
);

revoke execute on function public.is_community_admin(uuid,uuid) from public, anon, authenticated;
revoke execute on function public.is_community_member(uuid,uuid) from public, anon, authenticated;
revoke execute on function public.is_conversation_member(uuid,uuid) from public, anon, authenticated;
