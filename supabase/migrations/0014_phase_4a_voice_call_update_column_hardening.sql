-- Phase 4A hardening: call participants may change call state only, never participant identity or history ownership.
revoke update on public.calls from authenticated;
grant update(status,connected_at,ended_at,duration_seconds,end_reason) on public.calls to authenticated;
