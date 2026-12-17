-- Phase 3A Communities. Applied remotely as phase_3a_communities.
create table if not exists public.communities (
 id uuid primary key default gen_random_uuid(),
 name text not null check(length(trim(name)) between 2 and 80),
 photo_url text, description text not null default '' check(length(description)<=1000),
 category text not null check(category in ('Local Area','Church','School','Stokvel','Sports','Business','Music','Youth','Family','Other')),
 country text not null, province text not null, town text not null,
 visibility text not null check(visibility in ('public','private')),
 is_official boolean not null default false,
 created_by uuid not null references auth.users(id) on delete restrict,
 conversation_id uuid not null unique references public.conversations(id) on delete cascade,
 pinned_announcement text, pinned_by uuid references auth.users(id) on delete set null,
 created_at timestamptz not null default now(), updated_at timestamptz not null default now()
);
create index if not exists communities_public_search_idx on public.communities(visibility,category,country,province,town);
create index if not exists communities_name_search_idx on public.communities using gin(to_tsvector('simple',name));
create table if not exists public.community_members(
 community_id uuid not null references public.communities(id) on delete cascade,
 user_id uuid not null references auth.users(id) on delete cascade,
 role text not null default 'member' check(role in ('admin','member')),
 status text not null default 'active' check(status in ('pending','active')),
 joined_at timestamptz not null default now(), primary key(community_id,user_id)
);
create index if not exists community_members_user_idx on public.community_members(user_id,status);
create table if not exists public.community_reports(
 id uuid primary key default gen_random_uuid(),
 community_id uuid not null references public.communities(id) on delete cascade,
 reporter_id uuid not null references auth.users(id) on delete cascade,
 reason text not null check(length(trim(reason)) between 3 and 500),
 created_at timestamptz not null default now(), unique(community_id,reporter_id)
);
create or replace function public.is_community_member(target_community uuid,target_user uuid default auth.uid())
returns boolean language sql stable security definer set search_path=public as $$
 select exists(select 1 from public.community_members cm where cm.community_id=target_community and cm.user_id=target_user and cm.status='active');
$$;
create or replace function public.is_community_admin(target_community uuid,target_user uuid default auth.uid())
returns boolean language sql stable security definer set search_path=public as $$
 select exists(select 1 from public.community_members cm where cm.community_id=target_community and cm.user_id=target_user and cm.status='active' and cm.role='admin');
$$;
revoke all on function public.is_community_member(uuid,uuid) from public;
revoke all on function public.is_community_admin(uuid,uuid) from public;
grant execute on function public.is_community_member(uuid,uuid) to authenticated;
grant execute on function public.is_community_admin(uuid,uuid) to authenticated;
create or replace function public.create_community(p_name text,p_photo_url text,p_description text,p_category text,p_country text,p_province text,p_town text,p_visibility text)
returns uuid language plpgsql security definer set search_path=public as $$
declare v_uid uuid:=auth.uid(); v_count integer; v_conversation uuid; v_community uuid;
begin
 if v_uid is null then raise exception 'Sign in to create a community'; end if;
 if not exists(select 1 from public.profiles p where p.id=v_uid and nullif(trim(coalesce(p.avatar_url,'')),'') is not null and nullif(trim(coalesce(p.city,'')),'') is not null) then raise exception 'Add a profile photo and town to your profile before creating a community'; end if;
 select count(*) into v_count from public.community_members where user_id=v_uid and role='admin' and status='active';
 if v_count>=3 then raise exception 'You can create up to 3 communities'; end if;
 if p_category not in ('Local Area','Church','School','Stokvel','Sports','Business','Music','Youth','Family','Other') then raise exception 'Choose a valid category'; end if;
 if p_visibility not in ('public','private') then raise exception 'Choose Public or Private'; end if;
 if length(trim(coalesce(p_name,''))) not between 2 and 80 then raise exception 'Community name must be 2 to 80 characters'; end if;
 insert into public.conversations(conversation_type,title,created_by) values('group',trim(p_name),v_uid) returning id into v_conversation;
 insert into public.conversation_members(conversation_id,user_id,role) values(v_conversation,v_uid,'owner');
 insert into public.communities(name,photo_url,description,category,country,province,town,visibility,created_by,conversation_id)
 values(trim(p_name),nullif(trim(p_photo_url),''),coalesce(p_description,''),p_category,trim(p_country),trim(p_province),trim(p_town),p_visibility,v_uid,v_conversation) returning id into v_community;
 insert into public.community_members(community_id,user_id,role,status) values(v_community,v_uid,'admin','active');
 return v_community;
end; $$;
revoke all on function public.create_community(text,text,text,text,text,text,text,text) from public;
grant execute on function public.create_community(text,text,text,text,text,text,text,text) to authenticated;
create or replace function public.join_community(p_community uuid) returns text language plpgsql security definer set search_path=public as $$
declare v_visibility text; v_conversation uuid; v_status text;
begin
 if auth.uid() is null then raise exception 'Sign in to join'; end if;
 select visibility,conversation_id into v_visibility,v_conversation from public.communities where id=p_community;
 if not found then raise exception 'Community not found'; end if;
 v_status:=case when v_visibility='public' then 'active' else 'pending' end;
 insert into public.community_members(community_id,user_id,role,status) values(p_community,auth.uid(),'member',v_status) on conflict(community_id,user_id) do update set status=excluded.status;
 if v_status='active' then insert into public.conversation_members(conversation_id,user_id,role) values(v_conversation,auth.uid(),'member') on conflict do nothing; end if;
 return v_status;
end; $$;
revoke all on function public.join_community(uuid) from public;
grant execute on function public.join_community(uuid) to authenticated;
create or replace function public.review_community_request(p_community uuid,p_user uuid,p_approve boolean) returns void language plpgsql security definer set search_path=public as $$
declare v_conversation uuid;
begin
 if not public.is_community_admin(p_community) then raise exception 'Only community admins can approve requests'; end if;
 select conversation_id into v_conversation from public.communities where id=p_community;
 if p_approve then update public.community_members set status='active',joined_at=now() where community_id=p_community and user_id=p_user and status='pending'; if not found then raise exception 'Pending request not found'; end if; insert into public.conversation_members(conversation_id,user_id,role) values(v_conversation,p_user,'member') on conflict do nothing;
 else delete from public.community_members where community_id=p_community and user_id=p_user and status='pending'; end if;
end; $$;
revoke all on function public.review_community_request(uuid,uuid,boolean) from public;
grant execute on function public.review_community_request(uuid,uuid,boolean) to authenticated;
create or replace function public.leave_community(p_community uuid) returns void language plpgsql security definer set search_path=public as $$
declare v_conversation uuid; v_role text; v_admins integer;
begin
 select c.conversation_id,cm.role into v_conversation,v_role from public.communities c join public.community_members cm on cm.community_id=c.id where c.id=p_community and cm.user_id=auth.uid() and cm.status='active';
 if not found then raise exception 'You are not an active member'; end if;
 if v_role='admin' then select count(*) into v_admins from public.community_members where community_id=p_community and role='admin' and status='active' and user_id<>auth.uid(); if v_admins=0 then raise exception 'Promote another admin before leaving this community'; end if; end if;
 delete from public.community_members where community_id=p_community and user_id=auth.uid();
 delete from public.conversation_members where conversation_id=v_conversation and user_id=auth.uid();
end; $$;
revoke all on function public.leave_community(uuid) from public;
grant execute on function public.leave_community(uuid) to authenticated;
create or replace function public.remove_community_member(p_community uuid,p_user uuid) returns void language plpgsql security definer set search_path=public as $$
declare v_conversation uuid;
begin
 if not public.is_community_admin(p_community) then raise exception 'Only admins can remove members'; end if;
 select conversation_id into v_conversation from public.communities where id=p_community;
 if exists(select 1 from public.community_members where community_id=p_community and user_id=p_user and role='admin') then raise exception 'Another admin cannot be removed'; end if;
 delete from public.community_members where community_id=p_community and user_id=p_user;
 delete from public.conversation_members where conversation_id=v_conversation and user_id=p_user;
end; $$;
revoke all on function public.remove_community_member(uuid,uuid) from public;
grant execute on function public.remove_community_member(uuid,uuid) to authenticated;
create or replace function public.pin_community_announcement(p_community uuid,p_announcement text) returns void language plpgsql security definer set search_path=public as $$
begin
 if not public.is_community_admin(p_community) then raise exception 'Only admins can pin announcements'; end if;
 if length(coalesce(p_announcement,''))>1000 then raise exception 'Announcement is too long'; end if;
 update public.communities set pinned_announcement=nullif(trim(p_announcement),''),pinned_by=case when nullif(trim(p_announcement),'') is null then null else auth.uid() end,updated_at=now() where id=p_community;
end; $$;
revoke all on function public.pin_community_announcement(uuid,text) from public;
grant execute on function public.pin_community_announcement(uuid,text) to authenticated;
alter table public.communities enable row level security;
alter table public.community_members enable row level security;
alter table public.community_reports enable row level security;
create policy "Public communities and community members can read" on public.communities for select to authenticated using(visibility='public' or public.is_community_member(id) or exists(select 1 from public.community_members cm where cm.community_id=id and cm.user_id=auth.uid() and cm.status='pending'));
create policy "Admins can update communities" on public.communities for update to authenticated using(public.is_community_admin(id)) with check(public.is_community_admin(id));
revoke update on public.communities from authenticated;
grant update(name,photo_url,description,category,country,province,town,visibility,pinned_announcement,pinned_by,updated_at) on public.communities to authenticated;
create policy "Members can read community member rows" on public.community_members for select to authenticated using((status='active' and public.is_community_member(community_id)) or user_id=auth.uid() or public.is_community_admin(community_id));
create policy "Admins can update community membership" on public.community_members for update to authenticated using(public.is_community_admin(community_id)) with check(public.is_community_admin(community_id));
create policy "Users can report communities" on public.community_reports for insert to authenticated with check(reporter_id=auth.uid());
create policy "Admins can read community reports" on public.community_reports for select to authenticated using(public.is_community_admin(community_id));
grant select on public.communities,public.community_members to authenticated;
grant select,insert on public.community_reports to authenticated;
drop policy if exists "members can read messages" on public.messages;
create policy "Members can read messages" on public.messages for select to authenticated using(public.is_conversation_member(conversation_id) and (not exists(select 1 from public.communities c where c.conversation_id=messages.conversation_id) or exists(select 1 from public.communities c join public.community_members cm on cm.community_id=c.id where c.conversation_id=messages.conversation_id and cm.user_id=auth.uid() and cm.status='active')));
drop policy if exists "members can send as themselves" on public.messages;
create policy "Members can send as themselves" on public.messages for insert to authenticated with check(sender_id=auth.uid() and public.is_conversation_member(conversation_id) and (not exists(select 1 from public.communities c where c.conversation_id=messages.conversation_id) or exists(select 1 from public.communities c join public.community_members cm on cm.community_id=c.id where c.conversation_id=messages.conversation_id and cm.user_id=auth.uid() and cm.status='active')));
insert into storage.buckets(id,name,public,file_size_limit,allowed_mime_types) values('community-photos','community-photos',true,5242880,array['image/jpeg','image/png','image/webp']) on conflict(id) do update set public=true,file_size_limit=5242880,allowed_mime_types=array['image/jpeg','image/png','image/webp'];
create policy "Community photos are publicly readable" on storage.objects for select to public using(bucket_id='community-photos');
create policy "Users upload community photos into own folder" on storage.objects for insert to authenticated with check(bucket_id='community-photos' and (storage.foldername(name))[1]=auth.uid()::text);
create policy "Users update own community photos" on storage.objects for update to authenticated using(bucket_id='community-photos' and (storage.foldername(name))[1]=auth.uid()::text) with check(bucket_id='community-photos' and (storage.foldername(name))[1]=auth.uid()::text);
