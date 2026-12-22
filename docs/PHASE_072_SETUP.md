# African Connect 0.7.2 setup

## Supabase migration
Apply `supabase/migrations/0023_phase_072_offline_radio_ai.sql` after migration 0022.

## Edge Function
Deploy `ai-business-helper`:
```sh
supabase functions deploy ai-business-helper
supabase secrets set OPENAI_API_KEY=...
supabase secrets set OPENAI_MODEL=gpt-4o-mini
```
The function checks the signed-in user. If OPENAI_API_KEY is absent it returns a manual-mode response; it does not fabricate generated content. Never put this key in the mobile app.

## Radio moderation
Radio uploads are pending by default. With no fingerprint provider, every submission remains manual_review and must be checked by an administrator before approval. The migration does not grant client-side admin privileges. Admin moderation must be performed using the Supabase dashboard/service-role protected tooling. Do not publish tracks until ownership and copyright are checked. Audio bucket limit: 15 MB; cover limit: 5 MB. Duration is constrained to 15 minutes by the song table.

## Radio advertising
Boost price labels are product placeholders only: R5 / 1 day, R10 / 3 days, R50 / 30 days. No checkout or automatic activation is implemented. An administrator must activate ads manually.

## Known integration gaps
The server schema and AI endpoint are foundations, not a completed end-user radio upload/moderation experience. ACRCloud-compatible fingerprint integration is not enabled until `ACRCLOUD_ACCESS_KEY`, `ACRCLOUD_ACCESS_SECRET`, and a server-side fingerprint endpoint are configured. No mobile client key is permitted.
