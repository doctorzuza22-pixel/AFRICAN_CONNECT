create table if not exists public.push_tokens (id uuid primary key default gen_random_uuid(), user_id uuid not null references auth.users(id) on delete cascade, expo_push_token text not null unique, platform text not null check (platform in ('ios','android','web')), created_at timestamptz not null default now(), updated_at timestamptz not null default now());
create index if not exists push_tokens_user_id_idx on public.push_tokens(user_id);
alter table public.push_tokens enable row level security;
drop policy if exists "Users manage their own push tokens" on public.push_tokens;
create policy "Users manage their own push tokens" on public.push_tokens for all to authenticated using (auth.uid() = user_id) with check (auth.uid() = user_id);

create table if not exists public.user_reports (id uuid primary key default gen_random_uuid(), reporter_id uuid not null references auth.users(id) on delete cascade, reported_user_id uuid not null references auth.users(id) on delete cascade, reason text not null default 'Reported by user', created_at timestamptz not null default now(), constraint user_reports_not_self check (reporter_id <> reported_user_id));
create index if not exists user_reports_created_at_idx on public.user_reports(created_at desc);
alter table public.user_reports enable row level security;
drop policy if exists "Users submit reports" on public.user_reports;
create policy "Users submit reports" on public.user_reports for insert to authenticated with check (auth.uid() = reporter_id and reporter_id <> reported_user_id);
drop policy if exists "Users read own reports" on public.user_reports;
create policy "Users read own reports" on public.user_reports for select to authenticated using (auth.uid() = reporter_id);

create table if not exists public.user_blocks (blocker_id uuid not null references auth.users(id) on delete cascade, blocked_user_id uuid not null references auth.users(id) on delete cascade, created_at timestamptz not null default now(), primary key (blocker_id, blocked_user_id), constraint user_blocks_not_self check (blocker_id <> blocked_user_id));
alter table public.user_blocks enable row level security;
drop policy if exists "Users manage their own blocks" on public.user_blocks;
create policy "Users manage their own blocks" on public.user_blocks for all to authenticated using (auth.uid() = blocker_id) with check (auth.uid() = blocker_id and blocker_id <> blocked_user_id);
