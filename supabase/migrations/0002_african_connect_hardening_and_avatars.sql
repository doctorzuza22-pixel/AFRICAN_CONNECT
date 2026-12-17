-- African Connect hardening + profile avatar storage.
-- Requires 0001_messaging_foundation.sql first.
create schema if not exists private;
revoke all on schema private from public,anon,authenticated;
grant usage on schema private to authenticated;
create or replace function private.is_conversation_member(target_conversation uuid,target_user uuid default auth.uid())
returns boolean language sql stable security definer set search_path='' as $$
select exists(select 1 from public.conversation_members cm where cm.conversation_id=target_conversation and cm.user_id=target_user); $$;
revoke all on function private.is_conversation_member(uuid,uuid) from public,anon;
grant execute on function private.is_conversation_member(uuid,uuid) to authenticated;
revoke all on function public.is_conversation_member(uuid,uuid) from public,anon,authenticated;
drop policy if exists "members can read conversations" on public.conversations;
drop policy if exists "members read conversations" on public.conversations;
create policy "members read conversations" on public.conversations for select to authenticated using(private.is_conversation_member(id));
drop policy if exists "members can read membership" on public.conversation_members;
drop policy if exists "members read membership" on public.conversation_members;
drop policy if exists "members read memberships" on public.conversation_members;
create policy "members read memberships" on public.conversation_members for select to authenticated using(private.is_conversation_member(conversation_id));
drop policy if exists "members can read messages" on public.messages;
drop policy if exists "members read messages" on public.messages;
create policy "members read messages" on public.messages for select to authenticated using(private.is_conversation_member(conversation_id));
drop policy if exists "members can send as themselves" on public.messages;
drop policy if exists "members send as themselves" on public.messages;
create policy "members send as themselves" on public.messages for insert to authenticated with check(sender_id=(select auth.uid()) and private.is_conversation_member(conversation_id));
drop policy if exists "users can insert their own profile" on public.profiles;
drop policy if exists "users insert their own profile" on public.profiles;
create policy "users insert their own profile" on public.profiles for insert to authenticated with check(id=(select auth.uid()));
drop policy if exists "users can update their own profile" on public.profiles;
drop policy if exists "users update their own profile" on public.profiles;
create policy "users update their own profile" on public.profiles for update to authenticated using(id=(select auth.uid())) with check(id=(select auth.uid()));
drop policy if exists "authenticated users can create conversations" on public.conversations;
drop policy if exists "authenticated create own conversations" on public.conversations;
create policy "authenticated create own conversations" on public.conversations for insert to authenticated with check(created_by=(select auth.uid()));
revoke all on function public.handle_new_user() from public,anon,authenticated;
revoke all on function public.touch_conversation_on_message() from public,anon,authenticated;
revoke all on function public.create_conversation(uuid[],text,text) from public,anon;
grant execute on function public.create_conversation(uuid[],text,text) to authenticated;
insert into storage.buckets(id,name,public,file_size_limit,allowed_mime_types)
values('avatars','avatars',true,5242880,array['image/jpeg','image/png','image/webp'])
on conflict(id) do update set public=true,file_size_limit=5242880,allowed_mime_types=array['image/jpeg','image/png','image/webp'];
drop policy if exists "avatar images are publicly readable" on storage.objects;
create policy "avatar images are publicly readable" on storage.objects for select using(bucket_id='avatars');
drop policy if exists "users upload own avatar" on storage.objects;
create policy "users upload own avatar" on storage.objects for insert to authenticated with check(bucket_id='avatars' and (storage.foldername(name))[1]=(select auth.uid())::text);
drop policy if exists "users update own avatar" on storage.objects;
create policy "users update own avatar" on storage.objects for update to authenticated using(bucket_id='avatars' and (storage.foldername(name))[1]=(select auth.uid())::text) with check(bucket_id='avatars' and (storage.foldername(name))[1]=(select auth.uid())::text);
drop policy if exists "users delete own avatar" on storage.objects;
create policy "users delete own avatar" on storage.objects for delete to authenticated using(bucket_id='avatars' and (storage.foldername(name))[1]=(select auth.uid())::text);
