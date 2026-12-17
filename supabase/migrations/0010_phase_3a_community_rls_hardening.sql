-- Phase 3A security hardening: remove legacy permissive message policies.
drop policy if exists "members read messages" on public.messages;
drop policy if exists "members send as themselves" on public.messages;
drop policy if exists "members can read messages" on public.messages;
drop policy if exists "members can send as themselves" on public.messages;
drop policy if exists "Members can read messages" on public.messages;
drop policy if exists "Members can send as themselves" on public.messages;
create policy "Members can read messages" on public.messages for select to authenticated
using (public.is_conversation_member(conversation_id) and (not exists(select 1 from public.communities c where c.conversation_id=messages.conversation_id) or exists(select 1 from public.communities c join public.community_members cm on cm.community_id=c.id where c.conversation_id=messages.conversation_id and cm.user_id=(select auth.uid()) and cm.status='active')));
create policy "Members can send as themselves" on public.messages for insert to authenticated
with check(sender_id=(select auth.uid()) and public.is_conversation_member(conversation_id) and (not exists(select 1 from public.communities c where c.conversation_id=messages.conversation_id) or exists(select 1 from public.communities c join public.community_members cm on cm.community_id=c.id where c.conversation_id=messages.conversation_id and cm.user_id=(select auth.uid()) and cm.status='active')));
revoke all on function public.is_community_member(uuid,uuid) from anon,public;
revoke all on function public.is_community_admin(uuid,uuid) from anon,public;
revoke all on function public.create_community(text,text,text,text,text,text,text,text) from anon,public;
revoke all on function public.join_community(uuid) from anon,public;
revoke all on function public.review_community_request(uuid,uuid,boolean) from anon,public;
revoke all on function public.leave_community(uuid) from anon,public;
revoke all on function public.remove_community_member(uuid,uuid) from anon,public;
revoke all on function public.pin_community_announcement(uuid,text) from anon,public;
grant execute on function public.is_community_member(uuid,uuid) to authenticated;
grant execute on function public.is_community_admin(uuid,uuid) to authenticated;
grant execute on function public.create_community(text,text,text,text,text,text,text,text) to authenticated;
grant execute on function public.join_community(uuid) to authenticated;
grant execute on function public.review_community_request(uuid,uuid,boolean) to authenticated;
grant execute on function public.leave_community(uuid) to authenticated;
grant execute on function public.remove_community_member(uuid,uuid) to authenticated;
grant execute on function public.pin_community_announcement(uuid,text) to authenticated;
drop policy if exists "Public communities and community members can read" on public.communities;
create policy "Public communities and community members can read" on public.communities for select to authenticated
using (visibility='public' or public.is_community_member(id) or exists(select 1 from public.community_members cm where cm.community_id=id and cm.user_id=(select auth.uid()) and cm.status='pending'));
drop policy if exists "Members can read community member rows" on public.community_members;
create policy "Members can read community member rows" on public.community_members for select to authenticated
using ((status='active' and public.is_community_member(community_id)) or user_id=(select auth.uid()) or public.is_community_admin(community_id));
drop policy if exists "Users can report communities" on public.community_reports;
create policy "Users can report communities" on public.community_reports for insert to authenticated
with check (reporter_id=(select auth.uid()));
create index if not exists communities_created_by_idx on public.communities(created_by);
create index if not exists communities_pinned_by_idx on public.communities(pinned_by);
create index if not exists community_reports_reporter_idx on public.community_reports(reporter_id);
