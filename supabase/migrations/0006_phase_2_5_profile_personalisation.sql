-- Phase 2.5: full profiles, private user preferences and wallpaper storage.
alter table public.profiles
  add column if not exists full_name text not null default '',
  add column if not exists profession text,
  add column if not exists bio text,
  add column if not exists province text,
  add column if not exists city text,
  add column if not exists phone_number text,
  add column if not exists business_name text,
  add column if not exists cover_photo_url text;

update public.profiles
set full_name = coalesce(nullif(full_name,''), display_name, '')
where full_name = '';

create table if not exists public.user_preferences (
  user_id uuid primary key references auth.users(id) on delete cascade,
  appearance_mode text not null default 'system'
    check (appearance_mode in ('light','dark','system')),
  theme_color text not null default 'default'
    check (theme_color in ('default','pink','blue','purple','green','gold')),
  global_chat_wallpaper jsonb,
  chat_wallpapers jsonb not null default '{}'::jsonb
    check (jsonb_typeof(chat_wallpapers) = 'object'),
  updated_at timestamptz not null default now()
);

alter table public.user_preferences enable row level security;
drop policy if exists "users read own preferences" on public.user_preferences;
create policy "users read own preferences" on public.user_preferences
  for select to authenticated using (user_id = (select auth.uid()));
drop policy if exists "users insert own preferences" on public.user_preferences;
create policy "users insert own preferences" on public.user_preferences
  for insert to authenticated with check (user_id = (select auth.uid()));
drop policy if exists "users update own preferences" on public.user_preferences;
create policy "users update own preferences" on public.user_preferences
  for update to authenticated using (user_id = (select auth.uid()))
  with check (user_id = (select auth.uid()));
grant select, insert, update on public.user_preferences to authenticated;

insert into storage.buckets(id,name,public,file_size_limit,allowed_mime_types)
values ('profile-media','profile-media',true,8388608,array['image/jpeg','image/png','image/webp'])
on conflict(id) do update set public=true,file_size_limit=8388608,allowed_mime_types=array['image/jpeg','image/png','image/webp'];

drop policy if exists "profile media public read" on storage.objects;
create policy "profile media public read" on storage.objects
  for select using (bucket_id = 'profile-media');
drop policy if exists "users upload own profile media" on storage.objects;
create policy "users upload own profile media" on storage.objects
  for insert to authenticated with check (
    bucket_id = 'profile-media' and (storage.foldername(name))[1] = (select auth.uid())::text
  );
drop policy if exists "users update own profile media" on storage.objects;
create policy "users update own profile media" on storage.objects
  for update to authenticated using (
    bucket_id = 'profile-media' and (storage.foldername(name))[1] = (select auth.uid())::text
  ) with check (
    bucket_id = 'profile-media' and (storage.foldername(name))[1] = (select auth.uid())::text
  );
drop policy if exists "users delete own profile media" on storage.objects;
create policy "users delete own profile media" on storage.objects
  for delete to authenticated using (
    bucket_id = 'profile-media' and (storage.foldername(name))[1] = (select auth.uid())::text
  );

insert into storage.buckets(id,name,public,file_size_limit,allowed_mime_types)
values ('chat-wallpapers','chat-wallpapers',false,12582912,array['image/jpeg','image/png','image/webp'])
on conflict(id) do update set public=false,file_size_limit=12582912,allowed_mime_types=array['image/jpeg','image/png','image/webp'];

drop policy if exists "users read own chat wallpapers" on storage.objects;
create policy "users read own chat wallpapers" on storage.objects
  for select to authenticated using (
    bucket_id = 'chat-wallpapers' and (storage.foldername(name))[1] = (select auth.uid())::text
  );
drop policy if exists "users upload own chat wallpapers" on storage.objects;
create policy "users upload own chat wallpapers" on storage.objects
  for insert to authenticated with check (
    bucket_id = 'chat-wallpapers' and (storage.foldername(name))[1] = (select auth.uid())::text
  );
drop policy if exists "users update own chat wallpapers" on storage.objects;
create policy "users update own chat wallpapers" on storage.objects
  for update to authenticated using (
    bucket_id = 'chat-wallpapers' and (storage.foldername(name))[1] = (select auth.uid())::text
  ) with check (
    bucket_id = 'chat-wallpapers' and (storage.foldername(name))[1] = (select auth.uid())::text
  );
drop policy if exists "users delete own chat wallpapers" on storage.objects;
create policy "users delete own chat wallpapers" on storage.objects
  for delete to authenticated using (
    bucket_id = 'chat-wallpapers' and (storage.foldername(name))[1] = (select auth.uid())::text
  );
