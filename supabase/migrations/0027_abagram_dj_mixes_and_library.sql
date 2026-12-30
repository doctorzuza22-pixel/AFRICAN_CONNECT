-- AbaGram DJ Mixes and Music Library
-- Depends on 0023_phase_072_offline_radio_ai.sql being applied first.
-- No existing rows are deleted or rewritten.

create table if not exists public.dj_profiles (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null unique references auth.users(id) on delete cascade,
  dj_name text not null check (char_length(trim(dj_name)) between 2 and 80),
  genre text not null default 'Amapiano',
  town text,
  bio text not null default '',
  photo_path text,
  booking_contact text,
  status text not null default 'pending'
    check (status in ('pending','approved','rejected','banned')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.dj_mixes (
  id uuid primary key default gen_random_uuid(),
  dj_id uuid not null references public.dj_profiles(id) on delete cascade,
  uploaded_by uuid not null references auth.users(id) on delete cascade,
  title text not null check (char_length(trim(title)) between 1 and 120),
  genre text not null,
  town text,
  audio_path text not null,
  cover_path text,
  tracklist text not null default '',
  duration_seconds integer not null check (duration_seconds between 1 and 7200),
  file_size_bytes bigint not null check (file_size_bytes > 0 and file_size_bytes <= 52428800),
  made_mix boolean not null default false,
  responsibility_acknowledged boolean not null default false,
  takedown_acknowledged boolean not null default false,
  moderation_status text not null default 'pending'
    check (moderation_status in ('pending','approved','rejected','removed','blocked')),
  created_at timestamptz not null default now(),
  reviewed_at timestamptz,
  reviewed_by uuid references auth.users(id),
  rejection_reason text
);

create table if not exists public.dj_mix_plays (
  id uuid primary key default gen_random_uuid(),
  mix_id uuid not null references public.dj_mixes(id) on delete cascade,
  user_id uuid references auth.users(id) on delete set null,
  played_at timestamptz not null default now()
);

create table if not exists public.dj_mix_likes (
  mix_id uuid not null references public.dj_mixes(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (mix_id,user_id)
);

create table if not exists public.dj_follows (
  dj_id uuid not null references public.dj_profiles(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (dj_id,user_id),
  check (user_id <> (select user_id from public.dj_profiles where id=dj_id))
);

create table if not exists public.dj_mix_reports (
  id uuid primary key default gen_random_uuid(),
  mix_id uuid not null references public.dj_mixes(id) on delete cascade,
  reporter_id uuid not null references auth.users(id) on delete cascade,
  reason text not null check (char_length(trim(reason)) between 3 and 500),
  created_at timestamptz not null default now(),
  unique (mix_id,reporter_id)
);

create table if not exists public.music_playlists (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  name text not null check (char_length(trim(name)) between 1 and 80),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.music_playlist_items (
  id uuid primary key default gen_random_uuid(),
  playlist_id uuid not null references public.music_playlists(id) on delete cascade,
  song_id uuid references public.songs(id) on delete cascade,
  mix_id uuid references public.dj_mixes(id) on delete cascade,
  added_at timestamptz not null default now(),
  check ((song_id is not null)::integer + (mix_id is not null)::integer = 1),
  unique (playlist_id,song_id),
  unique (playlist_id,mix_id)
);

create index if not exists dj_mixes_public_feed_idx
  on public.dj_mixes (moderation_status,created_at desc);
create index if not exists dj_mixes_dj_idx on public.dj_mixes (dj_id,created_at desc);
create index if not exists dj_mix_plays_mix_idx on public.dj_mix_plays (mix_id,played_at desc);
create index if not exists dj_mix_reports_created_idx on public.dj_mix_reports (created_at desc);
create index if not exists music_playlist_items_playlist_idx on public.music_playlist_items (playlist_id,added_at desc);

alter table public.dj_profiles enable row level security;
alter table public.dj_mixes enable row level security;
alter table public.dj_mix_plays enable row level security;
alter table public.dj_mix_likes enable row level security;
alter table public.dj_follows enable row level security;
alter table public.dj_mix_reports enable row level security;
alter table public.music_playlists enable row level security;
alter table public.music_playlist_items enable row level security;

drop policy if exists "Public reads approved DJ profiles" on public.dj_profiles;
create policy "Public reads approved DJ profiles" on public.dj_profiles
for select to anon,authenticated using (status='approved' or user_id=auth.uid());
drop policy if exists "Users create own DJ profile" on public.dj_profiles;
create policy "Users create own DJ profile" on public.dj_profiles
for insert to authenticated with check (user_id=auth.uid() and status='pending');
drop policy if exists "Users update own pending DJ profile" on public.dj_profiles;
create policy "Users update own pending DJ profile" on public.dj_profiles
for update to authenticated using (user_id=auth.uid() and status='pending')
with check (user_id=auth.uid() and status='pending');

drop policy if exists "Public reads approved DJ mixes" on public.dj_mixes;
create policy "Public reads approved DJ mixes" on public.dj_mixes
for select to anon,authenticated using (
  moderation_status='approved'
  or uploaded_by=auth.uid()
);
drop policy if exists "DJs submit own mixes" on public.dj_mixes;
create policy "DJs submit own mixes" on public.dj_mixes
for insert to authenticated with check (
  uploaded_by=auth.uid()
  and made_mix=true
  and responsibility_acknowledged=true
  and takedown_acknowledged=true
  and moderation_status='pending'
  and exists(select 1 from public.dj_profiles d where d.id=dj_id and d.user_id=auth.uid())
);

drop policy if exists "Listeners record DJ mix plays" on public.dj_mix_plays;
create policy "Listeners record DJ mix plays" on public.dj_mix_plays
for insert to authenticated with check (
  user_id=auth.uid()
  and exists(select 1 from public.dj_mixes m where m.id=mix_id and m.moderation_status='approved')
);
drop policy if exists "DJ owners can read mix play counts" on public.dj_mix_plays;
create policy "DJ owners can read mix play counts" on public.dj_mix_plays
for select to authenticated using (
  exists(select 1 from public.dj_mixes m join public.dj_profiles d on d.id=m.dj_id
    where m.id=mix_id and d.user_id=auth.uid())
);

drop policy if exists "Users manage own DJ mix likes" on public.dj_mix_likes;
create policy "Users manage own DJ mix likes" on public.dj_mix_likes
for all to authenticated using (user_id=auth.uid())
with check (user_id=auth.uid() and exists(select 1 from public.dj_mixes m where m.id=mix_id and m.moderation_status='approved'));

drop policy if exists "Users manage own DJ follows" on public.dj_follows;
create policy "Users manage own DJ follows" on public.dj_follows
for all to authenticated using (user_id=auth.uid())
with check (user_id=auth.uid() and exists(select 1 from public.dj_profiles d where d.id=dj_id and d.status='approved'));

drop policy if exists "Users report DJ mixes" on public.dj_mix_reports;
create policy "Users report DJ mixes" on public.dj_mix_reports
for insert to authenticated with check (reporter_id=auth.uid());
drop policy if exists "Users read own DJ mix reports" on public.dj_mix_reports;
create policy "Users read own DJ mix reports" on public.dj_mix_reports
for select to authenticated using (reporter_id=auth.uid());

drop policy if exists "Owners manage music playlists" on public.music_playlists;
create policy "Owners manage music playlists" on public.music_playlists
for all to authenticated using (user_id=auth.uid()) with check (user_id=auth.uid());
drop policy if exists "Owners manage playlist items" on public.music_playlist_items;
create policy "Owners manage playlist items" on public.music_playlist_items
for all to authenticated using (
  exists(select 1 from public.music_playlists p where p.id=playlist_id and p.user_id=auth.uid())
) with check (
  exists(select 1 from public.music_playlists p where p.id=playlist_id and p.user_id=auth.uid())
);

revoke all on public.dj_profiles,public.dj_mixes,public.dj_mix_plays,public.dj_mix_likes,
  public.dj_follows,public.dj_mix_reports,public.music_playlists,public.music_playlist_items
from anon,authenticated;
grant select on public.dj_profiles,public.dj_mixes to anon,authenticated;
grant insert,update on public.dj_profiles to authenticated;
grant insert on public.dj_mixes,public.dj_mix_plays,public.dj_mix_reports to authenticated;
grant select,insert,delete on public.dj_mix_likes,public.dj_follows to authenticated;
grant select,insert,update,delete on public.music_playlists,public.music_playlist_items to authenticated;
grant select on public.dj_mix_plays to authenticated;

insert into storage.buckets(id,name,public,file_size_limit,allowed_mime_types)
values('dj-mix-audio','dj-mix-audio',false,52428800,array['audio/mpeg','audio/mp3'])
on conflict(id) do update set public=false,file_size_limit=52428800,allowed_mime_types=array['audio/mpeg','audio/mp3'];
insert into storage.buckets(id,name,public,file_size_limit,allowed_mime_types)
values('dj-mix-covers','dj-mix-covers',true,5242880,array['image/jpeg','image/png','image/webp'])
on conflict(id) do update set public=true,file_size_limit=5242880,allowed_mime_types=array['image/jpeg','image/png','image/webp'];

drop policy if exists "DJs upload own mix audio" on storage.objects;
create policy "DJs upload own mix audio" on storage.objects
for insert to authenticated with check (
  bucket_id='dj-mix-audio' and (storage.foldername(name))[1]=auth.uid()::text
);
drop policy if exists "DJs read own or approved mix audio" on storage.objects;
create policy "DJs read own or approved mix audio" on storage.objects
for select to authenticated using (
  bucket_id='dj-mix-audio' and (
    (storage.foldername(name))[1]=auth.uid()::text
    or exists(select 1 from public.dj_mixes m where m.audio_path=name and m.moderation_status='approved')
  )
);
drop policy if exists "Public reads DJ mix covers" on storage.objects;
create policy "Public reads DJ mix covers" on storage.objects
for select to public using (bucket_id='dj-mix-covers');
drop policy if exists "DJs upload own mix covers" on storage.objects;
create policy "DJs upload own mix covers" on storage.objects
for insert to authenticated with check (
  bucket_id='dj-mix-covers' and (storage.foldername(name))[1]=auth.uid()::text
);

-- Country and language preference are per-account and remain private under existing RLS.
alter table public.user_preferences
  add column if not exists country_code text not null default 'ZA',
  add column if not exists language_code text not null default 'en';
