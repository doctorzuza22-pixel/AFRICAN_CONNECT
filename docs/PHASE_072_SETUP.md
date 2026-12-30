# AbaGram 0.7.2 setup

## Apply migration 0023

Apply `supabase/migrations/0023_phase_072_offline_radio_ai.sql` after migration 0022, using Supabase SQL Editor or the CLI:

```sh
supabase db push
```

The migration adds:
- `messages.client_message_id` and a unique partial index for duplicate-safe queued delivery.
- Business listing fields `services`, `price_list`, `tags`, `status_caption`, plus `verification_tier` defaulting to `Informal`.
- Owner-only `business_drafts`.
- AbaGram Music `artist_profiles`, `songs`, `radio_plays`, `radio_likes`, `radio_reports`, `radio_ads`, RLS and Storage buckets/policies.
- Private `radio-audio` bucket (15 MB MP3 limit) and public `radio-covers` bucket (5 MB image limit).

Do not run migration 0023 before 0022.

## Deploy Edge Functions

```sh
supabase functions deploy ai-business-helper
supabase functions deploy music-moderation
supabase secrets set OPENAI_API_KEY=YOUR_SERVER_SIDE_KEY
supabase secrets set OPENAI_MODEL=gpt-4o-mini
supabase secrets set ABAGRAM_MUSIC_ADMIN_USER_IDS=UUID1,UUID2
```

- `OPENAI_API_KEY` is optional. Without it, the helper stores a manual draft. Never put the key in the Android app.
- `OPENAI_MODEL` is optional.
- `ABAGRAM_MUSIC_ADMIN_USER_IDS` is a comma-separated allowlist of Supabase Auth user UUIDs allowed to view pending songs/reports and approve, reject, remove or ban an artist.
- The deployed function needs the Supabase service-role secret in its Edge Function environment. Never expose it to the mobile app.
- The AI helper uses only facts from the user's text; prices, phone numbers, hours and location are not invented.

## AbaGram Music review rules

Artists select an MP3 and cover, provide title, genre, language, town and explicitly confirm the permission statement. MP3 uploads are capped at 15 MB and duplicate SHA-256 file hashes are rejected by the database unique constraint. Songs are inserted as `pending` and are never automatically published. Admin approval is manual. No ACRCloud adapter is active; do not configure fingerprint credentials and assume checks are running. Until a provider adapter is implemented and tested, admins must independently check rights and ownership before approval.

## Camera

Offline Clean AI, Golden and Kasi Pop preview overlays can be exported to Photos. Poster title/date/place are typed by the user. Business Pro background removal remains Coming soon until a server-side image provider is integrated; no image provider key is embedded in the app.

## Known limits in this release

- Voice messages and Status text/photo/video/voice can be queued offline and retried when online. Business listing photos themselves are not queued; save a manual business draft and add the photo when connected.
- Status and voice queue entries use persistent local file URIs; keep the app installed until sync completes.
- AbaGram Music ads and boost pricing are not activated; `radio_ads` is a schema foundation only. No payment is collected.
- MP3 metadata parsing and acoustic fingerprint matching are not implemented. Duplicate file hash and manual admin review are active safeguards.
- Physical-device testing, airplane-mode kill/reopen testing, and a real Supabase deployment are still required.


## AbaGram 0.7.4 review additions

- The existing AbaGram Music screen is extended with DJ profiles, DJ mix uploads, DJ follows, mix likes/reports, playlist contents and recent DJ mix history.
- DJ mixes are MP3-only, maximum 50 MiB and maximum 7,200 seconds. They remain pending until an allowlisted administrator approves them. Audio is private and streamed using short-lived signed URLs; no download feature is exposed.
- The admin function includes a server-side preview action for pending audio. Deploy `music-moderation` only after review and configure `ABAGRAM_MUSIC_ADMIN_USER_IDS` with the intended Supabase Auth UUIDs. Do not put the service-role key in the app.
- Migration `0029_abagram_music_genre_coverage.sql` expands song and DJ mix genres to Amapiano, Gospel, Afrobeat, Deep/Soulful House, Hip Hop, Maskandi, R&B, Old School, Traditional, House, Gqom and Afro House. It is applied to the connected Supabase project. Migration 0030 for DJ dashboard aggregates is also applied.
- The app review branch is `abagram-upgrade-review`. The new Android application ID remains `com.africanconnect.app`.

- Optional DJ owner dashboard totals use `get_my_dj_dashboard()` from migration `0030_dj_owner_dashboard_stats.sql`; the app keeps Music browse/upload available if this optional stats migration has not yet been applied.
