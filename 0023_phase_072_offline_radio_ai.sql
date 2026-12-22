-- African Connect 0.7.2 foundations. Apply after 0022.
-- Idempotent message delivery for offline retry queue.
alter table public.messages add column if not exists client_message_id text;
create unique index if not exists messages_client_message_id_uidx on public.messages(client_message_id) where client_message_id is not null;

-- Business owner tier and draft support. Existing businesses remain unchanged.
alter table public.businesses add column if not exists verification_tier text not null default 'Informal'
 check (verification_tier in ('Informal','SME','Registered','Established'));
alter table public.businesses add column if not exists ai_generated_at timestamptz;
alter table public.businesses add column if not exists services text[] not null default '{}';
alter table public.businesses add column if not exists price_list text not null default '';
alter table public.businesses add column if not exists tags text[] not null default '{}';
alter table public.businesses add column if not exists status_caption text not null default '';
grant update(services,price_list,tags,status_caption) on public.businesses to authenticated;
create table if not exists public.business_drafts(
 id uuid primary key default gen_random_uuid(), owner_id uuid not null references auth.users(id) on delete cascade,
 source_text text not null default '', payload jsonb not null default '{}'::jsonb,
 created_at timestamptz not null default now(), updated_at timestamptz not null default now()
);
alter table public.business_drafts enable row level security;
drop policy if exists "Owners manage business drafts" on public.business_drafts;
create policy "Owners manage business drafts" on public.business_drafts for all to authenticated using(owner_id=auth.uid()) with check(owner_id=auth.uid());

-- AC Radio catalogue and moderation. Songs are invisible to listeners until approved/live.
create table if not exists public.artist_profiles(
 id uuid primary key default gen_random_uuid(), user_id uuid not null unique references auth.users(id) on delete cascade,
 artist_name text not null check(char_length(trim(artist_name)) between 2 and 80),
 town text, bio text not null default '', status text not null default 'pending' check(status in ('pending','approved','rejected','banned')),
 created_at timestamptz not null default now(), updated_at timestamptz not null default now()
);
create table if not exists public.songs(
 id uuid primary key default gen_random_uuid(), artist_id uuid not null references public.artist_profiles(id) on delete cascade,
 uploaded_by uuid not null references auth.users(id) on delete cascade, title text not null check(char_length(trim(title)) between 1 and 120),
 genre text not null check(genre in ('Amapiano','Gospel','Afrobeat','Deep/Soulful House','Hip Hop','Maskandi','R&B','Old School','Traditional')),
 language text not null default 'Unknown', town text, audio_path text not null, cover_path text,
 duration_seconds integer check(duration_seconds between 1 and 900), file_sha256 text not null,
 explicit boolean not null default false, permission_granted boolean not null default false,
 moderation_status text not null default 'pending' check(moderation_status in ('pending','approved','rejected','removed','blocked')),
 fingerprint_status text not null default 'manual_review' check(fingerprint_status in ('manual_review','clear','matched','unavailable')),
 created_at timestamptz not null default now(), reviewed_at timestamptz, reviewed_by uuid references auth.users(id),
 unique(file_sha256)
);
create table if not exists public.radio_plays(id uuid primary key default gen_random_uuid(),song_id uuid not null references public.songs(id) on delete cascade,user_id uuid references auth.users(id) on delete set null,played_at timestamptz not null default now());
create table if not exists public.radio_likes(song_id uuid not null references public.songs(id) on delete cascade,user_id uuid not null references auth.users(id) on delete cascade,created_at timestamptz not null default now(),primary key(song_id,user_id));
create table if not exists public.radio_reports(id uuid primary key default gen_random_uuid(),song_id uuid not null references public.songs(id) on delete cascade,reporter_id uuid not null references auth.users(id) on delete cascade,reason text not null check(char_length(trim(reason)) between 3 and 500),created_at timestamptz not null default now(),unique(song_id,reporter_id));
create table if not exists public.radio_ads(id uuid primary key default gen_random_uuid(),business_id uuid not null references public.businesses(id) on delete cascade,audio_path text not null,starts_at timestamptz,ends_at timestamptz,boost_days integer not null default 1 check(boost_days in (1,3,30)),active boolean not null default false,approved_by uuid references auth.users(id),created_at timestamptz not null default now());
alter table public.artist_profiles enable row level security;
alter table public.songs enable row level security;
alter table public.radio_plays enable row level security;
alter table public.radio_likes enable row level security;
alter table public.radio_reports enable row level security;
alter table public.radio_ads enable row level security;
create policy "Public reads approved artists" on public.artist_profiles for select to anon,authenticated using(status='approved' or user_id=auth.uid());
create policy "Artists create own profile" on public.artist_profiles for insert to authenticated with check(user_id=auth.uid());
create policy "Artists update own pending profile" on public.artist_profiles for update to authenticated using(user_id=auth.uid() and status='pending') with check(user_id=auth.uid() and status='pending');
create policy "Listeners read live songs" on public.songs for select to anon,authenticated using(moderation_status='approved' or uploaded_by=auth.uid());
create policy "Artists submit own songs" on public.songs for insert to authenticated with check(uploaded_by=auth.uid() and permission_granted=true and moderation_status='pending' and fingerprint_status='manual_review');
create policy "Listeners record plays" on public.radio_plays for insert to authenticated with check(user_id=auth.uid());
create policy "Public aggregate play reads" on public.radio_plays for select to authenticated using(user_id=auth.uid());
create policy "Users manage own likes" on public.radio_likes for all to authenticated using(user_id=auth.uid()) with check(user_id=auth.uid());
create policy "Users submit song reports" on public.radio_reports for insert to authenticated with check(reporter_id=auth.uid());
create policy "Users read own reports" on public.radio_reports for select to authenticated using(reporter_id=auth.uid());
create policy "Public reads active radio ads" on public.radio_ads for select to anon,authenticated using(active=true and (starts_at is null or starts_at<=now()) and (ends_at is null or ends_at>now()));
-- Admin mutations are intentionally NOT granted to client roles. Use Supabase SQL editor/service-role admin tooling.
revoke all on public.artist_profiles,public.songs,public.radio_ads from anon,authenticated;
grant select on public.artist_profiles,public.songs,public.radio_ads to anon,authenticated;
grant insert on public.artist_profiles,public.songs,public.radio_plays,public.radio_reports to authenticated;
grant select,insert,update,delete on public.radio_likes to authenticated;
grant select,insert,update,delete on public.business_drafts to authenticated;
grant select on public.radio_plays,public.radio_reports to authenticated;
insert into storage.buckets(id,name,public,file_size_limit,allowed_mime_types)
values('radio-audio','radio-audio',false,15728640,array['audio/mpeg','audio/mp3','audio/mpeg3'])
on conflict(id) do update set public=false,file_size_limit=15728640,allowed_mime_types=array['audio/mpeg','audio/mp3','audio/mpeg3'];
insert into storage.buckets(id,name,public,file_size_limit,allowed_mime_types)
values('radio-covers','radio-covers',true,5242880,array['image/jpeg','image/png','image/webp'])
on conflict(id) do update set public=true,file_size_limit=5242880,allowed_mime_types=array['image/jpeg','image/png','image/webp'];
create policy "Artists upload own radio audio" on storage.objects for insert to authenticated with check(bucket_id='radio-audio' and (storage.foldername(name))[1]=auth.uid()::text);
create policy "Artists read own radio audio" on storage.objects for select to authenticated using(bucket_id='radio-audio' and (storage.foldername(name))[1]=auth.uid()::text);
create policy "Public reads radio covers" on storage.objects for select to public using(bucket_id='radio-covers');
create policy "Artists upload own radio covers" on storage.objects for insert to authenticated with check(bucket_id='radio-covers' and (storage.foldername(name))[1]=auth.uid()::text);

-- Allow authenticated listeners to create signed URLs only for approved tracks.
drop policy if exists "Listeners read approved radio audio" on storage.objects;
create policy "Listeners read approved radio audio" on storage.objects for select to authenticated
using(bucket_id='radio-audio' and exists(select 1 from public.songs s where s.audio_path=name and s.moderation_status='approved'));
