-- Phase 2.5: store a display-friendly country name alongside the ISO country code.
alter table public.profiles
  add column if not exists country text not null default 'South Africa';
