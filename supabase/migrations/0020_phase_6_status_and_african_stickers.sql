-- Phase 6: Status and African emoji/sticker foundation (0.7.0)
-- All exposed tables and storage objects are protected by RLS.

alter table public.profiles
  add column if not exists status_privacy text not null default 'my_chats_only'
    check (status_privacy in ('everyone','my_chats_only','selected')),
  add column if not exists status_hidden_user_ids uuid[] not null default '{}',
  add column if not exists allow_status_sharing boolean not null default false;

create table if not exists public.statuses (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid not null references auth.users(id) on delete cascade,
  media_type text not null check (media_type in ('image','video','voice','text','sticker')),
  media_path text,
  text_content text,
  caption text check (caption is null or char_length(caption) <= 500),
  background_color text,
  duration_seconds integer check (duration_seconds is null or duration_seconds between 1 and 60),
  shared_from_status_id uuid references public.statuses(id) on delete cascade,
  shared_from_user_id uuid references auth.users(id) on delete set null,
  created_at timestamptz not null default now(),
  expires_at timestamptz not null default (now() + interval '24 hours'),
  constraint status_content_present check (
    (media_type in ('image','video','voice') and media_path is not null)
    or (media_type in ('text','sticker') and text_content is not null)
  ),
  constraint status_shared_source_pair check (
    (shared_from_status_id is null and shared_from_user_id is null)
    or (shared_from_status_id is not null and shared_from_user_id is not null)
  )
);
create index if not exists statuses_owner_created_idx on public.statuses(owner_id, created_at desc);
create index if not exists statuses_expiry_idx on public.statuses(expires_at);
create index if not exists statuses_shared_source_idx on public.statuses(shared_from_status_id);

create table if not exists public.status_views (
  status_id uuid not null references public.statuses(id) on delete cascade,
  viewer_id uuid not null references auth.users(id) on delete cascade,
  viewed_at timestamptz not null default now(),
  primary key(status_id, viewer_id),
  constraint status_viewer_not_owner check (viewer_id is not null)
);
create index if not exists status_views_viewer_idx on public.status_views(viewer_id, viewed_at desc);

create table if not exists public.status_reactions (
  id uuid primary key default gen_random_uuid(),
  status_id uuid not null references public.statuses(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  reaction text not null check (reaction in ('❤️','😂','😍','😮','👏','🔥','🙏','👍')),
  created_at timestamptz not null default now(),
  unique(status_id, user_id)
);

create table if not exists public.status_shares (
  id uuid primary key default gen_random_uuid(),
  status_id uuid not null references public.statuses(id) on delete cascade,
  shared_by uuid not null references auth.users(id) on delete cascade,
  target_type text not null check (target_type in ('my_status','chat','community')),
  target_id uuid,
  created_at timestamptz not null default now(),
  constraint status_share_target check (
    (target_type = 'my_status' and target_id is null)
    or (target_type in ('chat','community') and target_id is not null)
  )
);
create index if not exists status_shares_status_idx on public.status_shares(status_id, created_at desc);

create table if not exists public.status_mutes (
  viewer_id uuid not null references auth.users(id) on delete cascade,
  muted_user_id uuid not null references auth.users(id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key(viewer_id, muted_user_id),
  check (viewer_id <> muted_user_id)
);

alter table public.statuses enable row level security;
alter table public.status_views enable row level security;
alter table public.status_reactions enable row level security;
alter table public.status_shares enable row level security;
alter table public.status_mutes enable row level security;

create or replace function private.can_view_status(p_status_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.statuses s
    join public.profiles owner_profile on owner_profile.id = s.owner_id
    where s.id = p_status_id
      and s.expires_at > now()
      and auth.uid() is not null
      and (
        s.owner_id = (select auth.uid())
        or (
          not exists (
            select 1 from public.user_blocks b
            where (b.blocker_id = s.owner_id and b.blocked_user_id = (select auth.uid()))
               or (b.blocker_id = (select auth.uid()) and b.blocked_user_id = s.owner_id)
          )
          and not exists (
            select 1 from public.status_mutes m
            where m.viewer_id = (select auth.uid()) and m.muted_user_id = s.owner_id
          )
          and not ((select auth.uid()) = any(owner_profile.status_hidden_user_ids))
          and (
            owner_profile.status_privacy = 'everyone'
            or (
              owner_profile.status_privacy = 'my_chats_only'
              and exists (
                select 1
                from public.conversation_members mine
                join public.conversations c on c.id = mine.conversation_id and c.conversation_type = 'direct'
                join public.conversation_members theirs on theirs.conversation_id = mine.conversation_id
                where mine.user_id = s.owner_id
                  and theirs.user_id = (select auth.uid())
              )
            )
            or (
              owner_profile.status_privacy = 'selected'
              and not ((select auth.uid()) = any(owner_profile.status_hidden_user_ids))
              and exists (
                select 1
                from public.conversation_members mine
                join public.conversations c on c.id = mine.conversation_id and c.conversation_type = 'direct'
                join public.conversation_members theirs on theirs.conversation_id = mine.conversation_id
                where mine.user_id = s.owner_id
                  and theirs.user_id = (select auth.uid())
              )
            )
          )
        )
      )
  );
$$;
revoke all on function private.can_view_status(uuid) from public, anon;
grant execute on function private.can_view_status(uuid) to authenticated;

create policy "Visible unexpired statuses" on public.statuses
  for select to authenticated using (private.can_view_status(id));
create policy "Owners create statuses" on public.statuses
  for insert to authenticated
  with check (
    owner_id = (select auth.uid())
    and expires_at > now()
    and expires_at <= created_at + interval '24 hours 1 minute'
    and (
      shared_from_status_id is null
      or exists (
        select 1 from public.statuses source
        join public.profiles source_owner on source_owner.id = source.owner_id
        where source.id = shared_from_status_id
          and source.expires_at > now()
          and source_owner.allow_status_sharing = true
          and private.can_view_status(source.id)
      )
    )
  );
create policy "Owners update own statuses" on public.statuses
  for update to authenticated using (owner_id = (select auth.uid()))
  with check (owner_id = (select auth.uid()));
create policy "Owners delete own statuses" on public.statuses
  for delete to authenticated using (owner_id = (select auth.uid()));

create policy "Status viewers insert own view" on public.status_views
  for insert to authenticated with check (
    viewer_id = (select auth.uid()) and private.can_view_status(status_id)
  );
create policy "Status owners and viewers read views" on public.status_views
  for select to authenticated using (
    viewer_id = (select auth.uid())
    or exists (select 1 from public.statuses s where s.id = status_id and s.owner_id = (select auth.uid()))
  );

create policy "Status reactions visible to owner and reactor" on public.status_reactions
  for select to authenticated using (
    user_id = (select auth.uid())
    or exists (select 1 from public.statuses s where s.id = status_id and s.owner_id = (select auth.uid()))
  );
create policy "Users react to visible statuses" on public.status_reactions
  for insert to authenticated with check (
    user_id = (select auth.uid()) and private.can_view_status(status_id)
  );
create policy "Users remove own status reactions" on public.status_reactions
  for delete to authenticated using (user_id = (select auth.uid()));

create policy "Status shares visible to owner and sharer" on public.status_shares
  for select to authenticated using (
    shared_by = (select auth.uid())
    or exists (select 1 from public.statuses s where s.id = status_id and s.owner_id = (select auth.uid()))
  );
create policy "Users share statuses when allowed" on public.status_shares
  for insert to authenticated with check (
    shared_by = (select auth.uid())
    and private.can_view_status(status_id)
    and exists (
      select 1 from public.statuses s
      join public.profiles p on p.id = s.owner_id
      where s.id = status_id and p.allow_status_sharing = true
    )
  );

create policy "Users manage their status mutes" on public.status_mutes
  for all to authenticated
  using (viewer_id = (select auth.uid()))
  with check (viewer_id = (select auth.uid()));

grant select, insert, update, delete on public.statuses to authenticated;
grant select, insert on public.status_views to authenticated;
grant select, insert, delete on public.status_reactions to authenticated;
grant select, insert on public.status_shares to authenticated;
grant select, insert, update, delete on public.status_mutes to authenticated;

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values (
  'status-media',
  'status-media',
  false,
  52428800,
  array['image/jpeg','image/png','image/webp','video/mp4','video/quicktime','audio/mp4','audio/m4a','audio/aac']
)
on conflict (id) do update set
  public = excluded.public,
  file_size_limit = excluded.file_size_limit,
  allowed_mime_types = excluded.allowed_mime_types;

create policy "Owners upload status media" on storage.objects
  for insert to authenticated with check (
    bucket_id = 'status-media'
    and (storage.foldername(name))[1] = (select auth.uid())::text
    and (storage.foldername(name))[2] ~* '^[0-9a-f]{8}-[0-9a-f]{4}-[1-8][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$'
  );
create policy "Visible status media can be read" on storage.objects
  for select to authenticated using (
    bucket_id = 'status-media'
    and (storage.foldername(name))[2] ~* '^[0-9a-f]{8}-[0-9a-f]{4}-[1-8][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$'
    and private.can_view_status(((storage.foldername(name))[2])::uuid)
  );
create policy "Owners delete status media" on storage.objects
  for delete to authenticated using (
    bucket_id = 'status-media'
    and (storage.foldername(name))[1] = (select auth.uid())::text
  );

-- Quoted Status metadata on existing chat messages (added after statuses exists).
alter table public.messages
  add column if not exists quoted_status_id uuid references public.statuses(id) on delete set null,
  add column if not exists quoted_status_text text,
  add column if not exists quoted_status_media_path text;
