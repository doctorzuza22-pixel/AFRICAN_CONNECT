-- Add a discriminator for voice and video call history/signalling.
alter table public.calls add column if not exists call_type text not null default 'voice' check(call_type in ('voice','video'));
create index if not exists calls_type_created_idx on public.calls(call_type,created_at desc);
