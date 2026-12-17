-- Public community membership lists can be counted/viewed; private memberships remain restricted.
drop policy if exists "Members can read community member rows" on public.community_members;
create policy "Members can read community member rows" on public.community_members for select to authenticated
using ((status='active' and (public.is_community_member(community_id) or exists(select 1 from public.communities c where c.id=community_id and c.visibility='public'))) or user_id=(select auth.uid()) or public.is_community_admin(community_id));
-- Transfer admin to the oldest active member when an admin leaves; delete an empty community.
create or replace function public.leave_community(p_community uuid) returns void
language plpgsql security definer set search_path=public as $$
declare v_conversation uuid; v_role text; v_next_admin uuid;
begin
 select c.conversation_id,cm.role into v_conversation,v_role from public.communities c join public.community_members cm on cm.community_id=c.id where c.id=p_community and cm.user_id=auth.uid() and cm.status='active';
 if not found then raise exception 'You are not an active member'; end if;
 if v_role='admin' then
  select user_id into v_next_admin from public.community_members where community_id=p_community and status='active' and user_id<>auth.uid() order by joined_at asc limit 1;
  if v_next_admin is not null then update public.community_members set role='admin' where community_id=p_community and user_id=v_next_admin;
  else delete from public.communities where id=p_community; return; end if;
 end if;
 delete from public.community_members where community_id=p_community and user_id=auth.uid();
 delete from public.conversation_members where conversation_id=v_conversation and user_id=auth.uid();
end; $$;
revoke all on function public.leave_community(uuid) from anon,public;
grant execute on function public.leave_community(uuid) to authenticated;
