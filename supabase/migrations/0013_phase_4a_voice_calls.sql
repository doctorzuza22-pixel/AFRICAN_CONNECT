-- Phase 4A: one-to-one audio calls. SDP offer/answer is sent through private Realtime Broadcast.
create table if not exists public.calls(id uuid primary key default gen_random_uuid(),caller_id uuid not null references auth.users(id) on delete cascade,receiver_id uuid not null references auth.users(id) on delete cascade,conversation_id uuid references public.conversations(id) on delete set null,status text not null default 'ringing' check(status in ('ringing','accepted','declined','missed','ended','failed','busy')),started_at timestamptz not null default now(),connected_at timestamptz,ended_at timestamptz,duration_seconds integer not null default 0 check(duration_seconds>=0),end_reason text,created_at timestamptz not null default now(),constraint calls_distinct_participants check(caller_id<>receiver_id));
create index if not exists calls_caller_created_idx on public.calls(caller_id,created_at desc);
create index if not exists calls_receiver_created_idx on public.calls(receiver_id,created_at desc);
alter table public.calls enable row level security;
drop policy if exists "Call participants can read their call history" on public.calls;
create policy "Call participants can read their call history" on public.calls for select to authenticated using(caller_id=(select auth.uid()) or receiver_id=(select auth.uid()));
drop policy if exists "Caller can create calls" on public.calls;
create policy "Caller can create calls" on public.calls for insert to authenticated with check(caller_id=(select auth.uid()) and receiver_id<>(select auth.uid()));
drop policy if exists "Call participants can update call status" on public.calls;
create policy "Call participants can update call status" on public.calls for update to authenticated using(caller_id=(select auth.uid()) or receiver_id=(select auth.uid())) with check(caller_id=(select auth.uid()) or receiver_id=(select auth.uid()));
grant select,insert,update on public.calls to authenticated;
drop policy if exists "Participants can receive private call broadcasts" on realtime.messages;
create policy "Participants can receive private call broadcasts" on realtime.messages for select to authenticated using(extension='broadcast' and ((split_part(realtime.topic(),':',1)='call' and exists(select 1 from public.calls c where c.id::text=split_part(realtime.topic(),':',2) and (c.caller_id=(select auth.uid()) or c.receiver_id=(select auth.uid())))) or (split_part(realtime.topic(),':',1)='user-inbox' and split_part(realtime.topic(),':',2)=(select auth.uid())::text)));
drop policy if exists "Participants can send private call broadcasts" on realtime.messages;
create policy "Participants can send private call broadcasts" on realtime.messages for insert to authenticated with check(extension='broadcast' and ((split_part(realtime.topic(),':',1)='call' and exists(select 1 from public.calls c where c.id::text=split_part(realtime.topic(),':',2) and (c.caller_id=(select auth.uid()) or c.receiver_id=(select auth.uid()))) or (split_part(realtime.topic(),':',1)='user-inbox' and split_part(realtime.topic(),':',2)=(select auth.uid())::text)));
