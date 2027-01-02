-- Replace the narrow SECURITY DEFINER view with a mirrored public-only table.
-- This preserves the public profile API while keeping private columns out of the public surface.

drop policy if exists "Owners create statuses" on public.statuses;
drop policy if exists "Users share statuses when allowed" on public.status_shares;
drop view if exists public.public_profiles;

create table public.public_profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  display_name text not null,
  full_name text,
  username text,
  country_code text,
  avatar_url text,
  cover_photo_url text,
  profession text,
  bio text,
  province text,
  city text,
  business_name text,
  country text,
  allow_status_sharing boolean not null default false
);

alter table public.public_profiles enable row level security;
revoke all on public.public_profiles from public, anon, authenticated;
grant select on public.public_profiles to anon, authenticated;

create policy "Public profile cards are readable"
on public.public_profiles
for select
to anon, authenticated
using (true);

create or replace function private.sync_public_profile()
returns trigger
language plpgsql
security definer
set search_path to ''
as $function$
begin
  if tg_op = 'DELETE' then
    delete from public.public_profiles where id = old.id;
    return old;
  end if;

  insert into public.public_profiles (
    id, display_name, full_name, username, country_code, avatar_url,
    cover_photo_url, profession, bio, province, city, business_name,
    country, allow_status_sharing
  ) values (
    new.id, new.display_name, new.full_name, new.username, new.country_code,
    new.avatar_url, new.cover_photo_url, new.profession, new.bio, new.province,
    new.city, new.business_name, new.country, new.allow_status_sharing
  )
  on conflict (id) do update set
    display_name = excluded.display_name,
    full_name = excluded.full_name,
    username = excluded.username,
    country_code = excluded.country_code,
    avatar_url = excluded.avatar_url,
    cover_photo_url = excluded.cover_photo_url,
    profession = excluded.profession,
    bio = excluded.bio,
    province = excluded.province,
    city = excluded.city,
    business_name = excluded.business_name,
    country = excluded.country,
    allow_status_sharing = excluded.allow_status_sharing;

  return new;
end;
$function$;

revoke all on function private.sync_public_profile() from public, anon, authenticated;

drop trigger if exists sync_public_profile_after_profile_change on public.profiles;
create trigger sync_public_profile_after_profile_change
after insert or update or delete on public.profiles
for each row execute function private.sync_public_profile();

insert into public.public_profiles (
  id, display_name, full_name, username, country_code, avatar_url,
  cover_photo_url, profession, bio, province, city, business_name,
  country, allow_status_sharing
)
select
  id, display_name, full_name, username, country_code, avatar_url,
  cover_photo_url, profession, bio, province, city, business_name,
  country, allow_status_sharing
from public.profiles
on conflict (id) do update set
  display_name = excluded.display_name,
  full_name = excluded.full_name,
  username = excluded.username,
  country_code = excluded.country_code,
  avatar_url = excluded.avatar_url,
  cover_photo_url = excluded.cover_photo_url,
  profession = excluded.profession,
  bio = excluded.bio,
  province = excluded.province,
  city = excluded.city,
  business_name = excluded.business_name,
  country = excluded.country,
  allow_status_sharing = excluded.allow_status_sharing;

create policy "Owners create statuses"
on public.statuses
for insert
to authenticated
with check (
  owner_id = (select auth.uid())
  and expires_at > now()
  and expires_at <= (created_at + interval '24 hours 1 minute')
  and (
    shared_from_status_id is null
    or exists (
      select 1
      from public.statuses source
      join public.public_profiles source_owner on source_owner.id = source.owner_id
      where source.id = statuses.shared_from_status_id
        and source.expires_at > now()
        and source_owner.allow_status_sharing = true
        and private.can_view_status(source.id)
    )
  )
);

create policy "Users share statuses when allowed"
on public.status_shares
for insert
to authenticated
with check (
  shared_by = (select auth.uid())
  and private.can_view_status(status_id)
  and exists (
    select 1
    from public.statuses source
    join public.public_profiles source_owner on source_owner.id = source.owner_id
    where source.id = status_shares.status_id
      and source_owner.allow_status_sharing = true
  )
);
