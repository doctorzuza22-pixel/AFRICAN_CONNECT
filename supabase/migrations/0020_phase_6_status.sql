-- Phase 6: Status updates, privacy, views, reactions, shares and expiry
create table if not exists public.statuses (
 id uuid primary key default gen_random_uuid(), owner_id uuid not null references auth.users(id) on delete cascade,
 status_type text not null check(status_type in ('photo','video','voice','text')), caption text, text_content text, duration_seconds integer check(duration_seconds is null or duration_seconds between 1 and 60),
 bg_color text not null default '#087F78' check(bg_color ~ '^#[0-9A-Fa-f]{6}$'), media_path text,
 privacy_mode text not null default 'my_chats' check(privacy_mode in ('everyone','my_chats')),
 hidden_user_ids uuid[] not null default '{}', allow_sharing boolean not null default false,
 original_status_id uuid references public.statuses(id) on delete cascade,
 original_owner_id uuid references auth.users(id) on delete set null,
 expires_at timestamptz not null default(now()+interval '24 hours'), created_at timestamptz not null default now(),
 constraint status_text_payload check(status_type<>'text' or (text_content is not null and length(trim(text_content))>0))
);
create index if not exists statuses_owner_created_idx on public.statuses(owner_id,created_at desc);
create index if not exists statuses_expiry_idx on public.statuses(expires_at);
create index if not exists statuses_original_idx on public.statuses(original_status_id);
create table if not exists public.status_views (
 id uuid primary key default gen_random_uuid(), status_id uuid not null references public.statuses(id) on delete cascade,
 viewer_id uuid not null references auth.users(id) on delete cascade, viewed_at timestamptz not null default now(), unique(status_id,viewer_id)
);
create index if not exists status_views_status_idx on public.status_views(status_id,viewed_at desc);
create table if not exists public.status_reactions (
 id uuid primary key default gen_random_uuid(), status_id uuid not null references public.statuses(id) on delete cascade,
 user_id uuid not null references auth.users(id) on delete cascade, emoji text not null check(emoji in ('❤️','😂','😮','👏','🔥')),
 created_at timestamptz not null default now(), unique(status_id,user_id)
);
create table if not exists public.status_shares (
 id uuid primary key default gen_random_uuid(), original_status_id uuid not null references public.statuses(id) on delete cascade,
 shared_by uuid not null references auth.users(id) on delete cascade,
 share_target text not null check(share_target in ('status','chat','community')), target_id uuid not null,
 shared_status_id uuid references public.statuses(id) on delete cascade, created_at timestamptz not null default now(),
 constraint status_share_target_shape check((share_target='status' and shared_status_id is not null and target_id=shared_status_id) or (share_target<>'status' and shared_status_id is null))
);
create index if not exists status_shares_original_idx on public.status_shares(original_status_id,created_at desc);
create table if not exists public.status_mutes (
 user_id uuid not null references auth.users(id) on delete cascade, muted_user_id uuid not null references auth.users(id) on delete cascade,
 created_at timestamptz not null default now(), primary key(user_id,muted_user_id), constraint status_mute_not_self check(user_id<>muted_user_id)
);
alter table public.messages add column if not exists status_reference_id uuid references public.statuses(id) on delete set null;

create or replace function private.can_view_status_audience(p_owner uuid,p_privacy text,p_hidden uuid[])
returns boolean language sql stable security definer set search_path=''
as $$
 select case
  when auth.uid() is null then false when auth.uid()=p_owner then true
  when auth.uid()=any(coalesce(p_hidden,'{}'::uuid[])) then false
  when exists(select 1 from public.user_blocks b where (b.blocker_id=auth.uid() and b.blocked_user_id=p_owner) or (b.blocker_id=p_owner and b.blocked_user_id=auth.uid())) then false
  when p_privacy='everyone' then true
  when p_privacy='my_chats' then exists(select 1 from public.conversation_members mine join public.conversations c on c.id=mine.conversation_id and c.conversation_type='direct' join public.conversation_members ownerm on ownerm.conversation_id=mine.conversation_id where mine.user_id=auth.uid() and ownerm.user_id=p_owner)
  else false end;
$$;
create or replace function private.can_view_status_record(p_status uuid)
returns boolean language plpgsql stable security definer set search_path=''
as $$
declare s record; o record;
begin
 select owner_id,privacy_mode,hidden_user_ids,expires_at,original_status_id into s from public.statuses where id=p_status;
 if not found then return false; end if;
 if auth.uid()=s.owner_id then return true; end if;
 if s.expires_at<=now() or not private.can_view_status_audience(s.owner_id,s.privacy_mode,s.hidden_user_ids) then return false; end if;
 if s.original_status_id is not null then
  select owner_id,privacy_mode,hidden_user_ids,expires_at,allow_sharing into o from public.statuses where id=s.original_status_id;
  if not found or o.expires_at<=now() or not o.allow_sharing or not private.can_view_status_audience(o.owner_id,o.privacy_mode,o.hidden_user_ids) then return false; end if;
 end if;
 return true;
end;
$$;
grant execute on function private.can_view_status_audience(uuid,text,uuid[]) to authenticated;
grant execute on function private.can_view_status_record(uuid) to authenticated;

alter table public.statuses enable row level security;
alter table public.status_views enable row level security;
alter table public.status_reactions enable row level security;
alter table public.status_shares enable row level security;
alter table public.status_mutes enable row level security;
drop policy if exists status_select_visible on public.statuses;
create policy status_select_visible on public.statuses for select to authenticated using(private.can_view_status_record(id));
drop policy if exists status_insert_own on public.statuses;
create policy status_insert_own on public.statuses for insert to authenticated with check(
 owner_id=auth.uid() and (original_status_id is null or exists(select 1 from public.statuses o where o.id=original_status_id and o.allow_sharing=true and private.can_view_status_record(o.id)))
 and expires_at<=now()+interval '24 hours'+interval '2 minutes' and expires_at>now() and (duration_seconds is null or duration_seconds between 1 and 60)
);
drop policy if exists status_update_own on public.statuses;
create policy status_update_own on public.statuses for update to authenticated using(owner_id=auth.uid()) with check(owner_id=auth.uid() and expires_at<=created_at+interval '24 hours'+interval '2 minutes');
drop policy if exists status_delete_own on public.statuses;
create policy status_delete_own on public.statuses for delete to authenticated using(owner_id=auth.uid());

drop policy if exists status_views_select_owner_or_viewer on public.status_views;
create policy status_views_select_owner_or_viewer on public.status_views for select to authenticated using(viewer_id=auth.uid() or exists(select 1 from public.statuses s where s.id=status_id and s.owner_id=auth.uid()));
drop policy if exists status_views_insert_self on public.status_views;
create policy status_views_insert_self on public.status_views for insert to authenticated with check(viewer_id=auth.uid() and private.can_view_status_record(status_id));
drop policy if exists status_views_update_self on public.status_views;
create policy status_views_update_self on public.status_views for update to authenticated using(viewer_id=auth.uid()) with check(viewer_id=auth.uid());

drop policy if exists status_reactions_select_visible on public.status_reactions;
create policy status_reactions_select_visible on public.status_reactions for select to authenticated using(private.can_view_status_record(status_id));
drop policy if exists status_reactions_insert_self on public.status_reactions;
create policy status_reactions_insert_self on public.status_reactions for insert to authenticated with check(user_id=auth.uid() and private.can_view_status_record(status_id));
drop policy if exists status_reactions_update_self on public.status_reactions;
create policy status_reactions_update_self on public.status_reactions for update to authenticated using(user_id=auth.uid()) with check(user_id=auth.uid() and private.can_view_status_record(status_id));
drop policy if exists status_reactions_delete_self on public.status_reactions;
create policy status_reactions_delete_self on public.status_reactions for delete to authenticated using(user_id=auth.uid());

drop policy if exists status_shares_select_owner_or_sharer on public.status_shares;
create policy status_shares_select_owner_or_sharer on public.status_shares for select to authenticated using(shared_by=auth.uid() or exists(select 1 from public.statuses s where s.id=original_status_id and s.owner_id=auth.uid()));
drop policy if exists status_shares_insert_authorized on public.status_shares;
create policy status_shares_insert_authorized on public.status_shares for insert to authenticated with check(
 shared_by=auth.uid() and private.can_view_status_record(original_status_id)
 and exists(select 1 from public.statuses s where s.id=original_status_id and s.allow_sharing=true)
 and ((share_target='status' and exists(select 1 from public.statuses s where s.id=shared_status_id and s.id=target_id and s.owner_id=auth.uid() and s.original_status_id=original_status_id))
  or (share_target='chat' and exists(select 1 from public.conversation_members cm where cm.conversation_id=target_id and cm.user_id=auth.uid()))
  or (share_target='community' and exists(select 1 from public.community_members cm where cm.community_id=target_id and cm.user_id=auth.uid() and cm.status='active')))
);
drop policy if exists status_shares_delete_sharer on public.status_shares;
create policy status_shares_delete_sharer on public.status_shares for delete to authenticated using(shared_by=auth.uid());
drop policy if exists status_mutes_manage_own on public.status_mutes;
create policy status_mutes_manage_own on public.status_mutes for all to authenticated using(user_id=auth.uid()) with check(user_id=auth.uid() and user_id<>muted_user_id);

insert into storage.buckets(id,name,public,file_size_limit,allowed_mime_types)
values('status-media','status-media',false,26214400,array['image/jpeg','image/png','image/webp','video/mp4','audio/mp4','audio/m4a','audio/aac','audio/mpeg'])
on conflict(id) do update set public=false,file_size_limit=26214400,allowed_mime_types=excluded.allowed_mime_types;
drop policy if exists status_media_upload_own_folder on storage.objects;
create policy status_media_upload_own_folder on storage.objects for insert to authenticated with check(bucket_id='status-media' and (storage.foldername(name))[1]=auth.uid()::text);
drop policy if exists status_media_read_visible_status on storage.objects;
create policy status_media_read_visible_status on storage.objects for select to authenticated using(bucket_id='status-media' and exists(select 1 from public.statuses s where s.media_path=name and private.can_view_status_record(s.id)));
drop policy if exists status_media_delete_own_folder on storage.objects;
create policy status_media_delete_own_folder on storage.objects for delete to authenticated using(bucket_id='status-media' and (storage.foldername(name))[1]=auth.uid()::text);
