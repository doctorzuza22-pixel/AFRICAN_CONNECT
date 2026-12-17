-- Phase 2.5 design/accessibility preference
alter table public.user_preferences
  add column if not exists text_size text not null default 'default'
  check (text_size in ('small', 'default', 'large', 'extra_large'));
