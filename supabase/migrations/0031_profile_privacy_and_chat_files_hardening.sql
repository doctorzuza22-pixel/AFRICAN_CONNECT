-- AbaGram security hardening: keep profile privacy fields private and enable member-only chat files.
-- Public profile fields are exposed through a narrow view; base profiles remain owner-readable.

create or replace view public.public_profiles
with (security_barrier = true, security_invoker = false)
as
select
  id,
  display_name,
  full_name,
  username,
  country_code,
  avatar_url,
  cover_photo_url,
  profession,
  bio,
  province,
  city,
  business_name,
  country,
  allow_status_sharing
from public.profiles;

revoke all on public.public_profiles from public;
grant select on public.public_profiles to anon, authenticated;

drop policy if exists "profiles are visible to authenticated users" on public.profiles;
drop policy if exists "users read own profile" on public.profiles;
create policy "users read own profile"
on public.profiles
for select
to authenticated
using ((select auth.uid()) = id);

revoke select on public.profiles from anon, public;
grant select on public.profiles to authenticated;

-- Keep status sharing enforced in the database while private status settings stay hidden.
drop policy if exists "Owners create statuses" on public.statuses;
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

drop policy if exists "Users share statuses when allowed" on public.status_shares;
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

-- chat-files is private. A file path is conversation_id/user_id/filename.
create policy "Conversation members read chat files"
on storage.objects
for select
to authenticated
using (
  bucket_id = 'chat-files'
  and case
    when (storage.foldername(name))[1] ~* '^[0-9a-f]{8}-[0-9a-f]{4}-[1-8][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$'
    then private.is_conversation_member(((storage.foldername(name))[1])::uuid)
    else false
  end
);

create policy "Conversation members upload chat files"
on storage.objects
for insert
to authenticated
with check (
  bucket_id = 'chat-files'
  and (storage.foldername(name))[2] = (select auth.uid())::text
  and case
    when (storage.foldername(name))[1] ~* '^[0-9a-f]{8}-[0-9a-f]{4}-[1-8][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$'
    then private.is_conversation_member(((storage.foldername(name))[1])::uuid)
    else false
  end
);

create policy "Owners delete own chat files"
on storage.objects
for delete
to authenticated
using (
  bucket_id = 'chat-files'
  and (storage.foldername(name))[2] = (select auth.uid())::text
  and case
    when (storage.foldername(name))[1] ~* '^[0-9a-f]{8}-[0-9a-f]{4}-[1-8][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$'
    then private.is_conversation_member(((storage.foldername(name))[1])::uuid)
    else false
  end
);
