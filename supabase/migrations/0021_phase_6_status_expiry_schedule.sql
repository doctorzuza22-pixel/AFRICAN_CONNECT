-- Phase 6: invoke private Status expiry cleanup every 15 minutes.
create extension if not exists pg_cron with schema pg_catalog;
create schema if not exists net;
create extension if not exists pg_net with schema net;

select cron.unschedule(jobid)
from cron.job
where jobname = 'ac-expire-statuses-every-15-minutes';

select cron.schedule(
  'ac-expire-statuses-every-15-minutes',
  '*/15 * * * *',
  $job$
    select net.http_post(
      url := 'https://wssmtyyaqymlkjbxjwtw.supabase.co/functions/v1/expire-statuses',
      headers := jsonb_build_object('Content-Type', 'application/json'),
      body := '{}'::jsonb
    ) as request_id;
  $job$
);
