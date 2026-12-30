-- AbaGram DJ moderation refinements. Additive only; existing music and social data is preserved.
alter table public.dj_profiles
  add column if not exists warning_count integer not null default 0 check (warning_count >= 0),
  add column if not exists last_warning text;

-- Keep row-level checks stable and avoid evaluating auth.uid() once per row.
drop policy if exists "Public reads approved DJ profiles" on public.dj_profiles;
create policy "Public reads approved DJ profiles" on public.dj_profiles
for select to anon,authenticated
using (status='approved' or user_id=(select auth.uid()));

drop policy if exists "Users create own DJ profile" on public.dj_profiles;
create policy "Users create own DJ profile" on public.dj_profiles
for insert to authenticated
with check (user_id=(select auth.uid()) and status='pending');

drop policy if exists "Users update own pending DJ profile" on public.dj_profiles;
create policy "Users update own pending DJ profile" on public.dj_profiles
for update to authenticated
using (user_id=(select auth.uid()) and status='pending')
with check (user_id=(select auth.uid()) and status='pending');

drop policy if exists "Public reads approved DJ mixes" on public.dj_mixes;
create policy "Public reads approved DJ mixes" on public.dj_mixes
for select to anon,authenticated
using (moderation_status='approved' or uploaded_by=(select auth.uid()));

drop policy if exists "DJs submit own mixes" on public.dj_mixes;
create policy "DJs submit own mixes" on public.dj_mixes
for insert to authenticated
with check (
 uploaded_by=(select auth.uid())
 and made_mix=true
 and responsibility_acknowledged=true
 and takedown_acknowledged=true
 and moderation_status='pending'
 and exists(select 1 from public.dj_profiles d where d.id=dj_id and d.user_id=(select auth.uid()))
);

drop policy if exists "Listeners record DJ mix plays" on public.dj_mix_plays;
create policy "Listeners record DJ mix plays" on public.dj_mix_plays
for insert to authenticated
with check (user_id=(select auth.uid()) and exists(select 1 from public.dj_mixes m where m.id=mix_id and m.moderation_status='approved'));

drop policy if exists "DJ owners can read mix play counts" on public.dj_mix_plays;
create policy "DJ owners can read mix play counts" on public.dj_mix_plays
for select to authenticated
using (exists(select 1 from public.dj_mixes m join public.dj_profiles d on d.id=m.dj_id where m.id=mix_id and d.user_id=(select auth.uid())));

drop policy if exists "Users manage own DJ mix likes" on public.dj_mix_likes;
create policy "Users manage own DJ mix likes" on public.dj_mix_likes
for all to authenticated
using (user_id=(select auth.uid()))
with check (user_id=(select auth.uid()) and exists(select 1 from public.dj_mixes m where m.id=mix_id and m.moderation_status='approved'));

drop policy if exists "Users manage own DJ follows" on public.dj_follows;
create policy "Users manage own DJ follows" on public.dj_follows
for all to authenticated
using (user_id=(select auth.uid()))
with check (user_id=(select auth.uid()) and exists(select 1 from public.dj_profiles d where d.id=dj_id and d.status='approved' and d.user_id<>(select auth.uid())));

drop policy if exists "Users report DJ mixes" on public.dj_mix_reports;
create policy "Users report DJ mixes" on public.dj_mix_reports
for insert to authenticated
with check (reporter_id=(select auth.uid()));

drop policy if exists "Users read own DJ mix reports" on public.dj_mix_reports;
create policy "Users read own DJ mix reports" on public.dj_mix_reports
for select to authenticated
using (reporter_id=(select auth.uid()));

drop policy if exists "Owners manage music playlists" on public.music_playlists;
create policy "Owners manage music playlists" on public.music_playlists
for all to authenticated
using (user_id=(select auth.uid()))
with check (user_id=(select auth.uid()));

drop policy if exists "Owners manage playlist items" on public.music_playlist_items;
create policy "Owners manage playlist items" on public.music_playlist_items
for all to authenticated
using (exists(select 1 from public.music_playlists p where p.id=playlist_id and p.user_id=(select auth.uid())))
with check (exists(select 1 from public.music_playlists p where p.id=playlist_id and p.user_id=(select auth.uid())));

grant select,insert,update,delete on public.music_playlists,public.music_playlist_items to authenticated;
grant select,insert,delete on public.dj_mix_likes,public.dj_follows to authenticated;
grant select,insert on public.dj_mix_plays,public.dj_mix_reports to authenticated;
