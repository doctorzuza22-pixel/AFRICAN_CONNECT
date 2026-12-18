-- Persist Status sticker overlay placement and size.
alter table public.statuses
  add column if not exists stickers jsonb not null default '[]'::jsonb;

alter table public.statuses
  drop constraint if exists statuses_stickers_array_check;

alter table public.statuses
  add constraint statuses_stickers_array_check
  check (jsonb_typeof(stickers) = 'array');
