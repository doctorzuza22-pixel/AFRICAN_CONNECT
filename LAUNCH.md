# African Connect — Phase 5 Launch Checklist

Version 0.6.2 · Android versionCode 12 · Package com.africanconnect.app

## Scope
Launch polish only. No payments, no group calls and no new social features.

## Push notifications — owner setup required
1. Create/select the Expo account; run `eas login` and `eas project:init`.
2. Copy the actual generated EAS project ID into `expo.extra.eas.projectId` in `app.json`. No placeholder ID is supplied.
3. In Firebase Console, register an Android app with package exactly `com.africanconnect.app`. Download `google-services.json`; keep it private and out of Git.
4. Base64-encode the exact `google-services.json` locally and save it as the GitHub Actions secret `GOOGLE_SERVICES_JSON_BASE64`. For EAS builds, add the same value as a private EAS environment variable. The dynamic `app.config.js` decodes it during build and enables `android.googleServicesFile`; `.gitignore` excludes the file. Do not commit it.
5. Enable Firebase Cloud Messaging HTTP v1. Create a least-privilege Google service account with FCM send permission and upload its JSON securely using Expo's FCM V1 credential flow / `eas credentials`. Never commit or share the key.
6. Rebuild after EAS/FCM setup. Test on two physical Android devices.
7. Deploy Supabase function `push-events`; set `PUSH_WEBHOOK_SECRET`. Supabase supplies `SUPABASE_URL` and `SUPABASE_SERVICE_ROLE_KEY`; never embed service role in the app.
8. Supabase Dashboard → Database → Webhooks: create POST webhooks for INSERT on `public.messages` and INSERT on `public.calls`, target `https://<project-ref>.supabase.co/functions/v1/push-events`, headers `x-webhook-secret: <secret>` and `Content-Type: application/json`.
9. Tokens are stored in `public.push_tokens` under user-owned RLS. Validate background delivery and tap routing. Remove invalid tokens reported by Expo.

## TURN reliability
1. STUN remains active when TURN is empty. App calls authenticated `turn-credentials` for optional short-lived credentials.
2. Free software option: self-host open-source coturn on a public server; coturn has no software licence fee, but the VPS, public IP and bandwidth still cost money. Paid managed options include providers such as Metered or Twilio Network Traversal; compare current free-tier limits, pricing, regions, bandwidth and support before purchase. Avoid unknown public TURN relays for production.
3. For coturn REST/HMAC-SHA1 compatible servers, set Supabase Edge Function secrets `TURN_URLS` (comma-separated TURN/TURNS URLs) and `TURN_SHARED_SECRET`. Never use static credentials in the app.
4. Deploy `turn-credentials`. It issues one-hour per-user credentials. If either secret is empty, it returns no TURN entries and the app falls back to STUN.
5. Managed providers with a different credential API need a provider-specific secure credential adapter. Do not paste provider secrets into Expo public variables.
6. Verify calls on separate carrier/Wi-Fi networks before launch.

## Supabase
- Apply migrations `0017_phase_5_launch_readiness`, `0018_enforce_user_blocks_for_messages_and_calls` and `0019_block_enforcement_call_policy`.
- Deploy `push-events`, `turn-credentials`, `delete-account`.
- Configure both database webhooks and Edge Function secrets.
- Test push token, report and block RLS with two unrelated accounts.
- Configure staff-only report review separately; clients cannot read other users' reports.

## Google Play
- Confirm legal operator identity, support email and public Privacy Policy / Terms URLs. In-app legal screens are drafts pending legal review.
- Confirm app name African Connect, permanent package `com.africanconnect.app`, icon, splash, version 0.6.2 and versionCode 12 before listing creation.
- Create Play Console listing; complete store description, category, contact details, target audience and content rating.
- Enable Play App Signing and create/secure an upload key. AAB from GitHub is only a build artifact; signing must be verified before upload.
- Data safety must truthfully disclose: account information (email, user ID, profile); user-generated content (messages, voice notes, profile/business/community content); app activity (message/call metadata); device identifiers (push token); diagnostics only if configured. Confirm encryption in transit, sharing, deletion and optionality from actual deployed configuration. Do not claim end-to-end encryption.
- Provide in-app account deletion and a public deletion request web page/process.
- Capture genuine screenshots: sign-in, Chats, direct chat, voice note, Communities, Discover, Calls history, voice call, video call, Profile, theme settings, Privacy Policy and Terms.
- Internal test with two physical devices and two accounts: auth, chat, voice notes, unread counts, communities, directory, calls, background notifications, tap routing, report/block, deletion and theme contrast.
- Resolve Play pre-launch report warnings; roll out gradually.

## Owner-only actions still required
Expo account/EAS project ID; Firebase app and FCM service account; Supabase function deployment, secrets and webhooks; TURN provider credentials; Play Console, upload signing and public legal URLs; physical-device/background/network tests; final Data safety declarations.


## Version 0.6.2 crash-recovery verification
- Status updates are not included in 0.6.2.
- Install over 0.6.1 without clearing app data, then separately test a clean install.
- Confirm splash shows the complete logo on black with contain sizing and safe margins.
- Confirm both paths reach sign-in or the authenticated home screen.
- If Android still terminates before the React error boundary appears, collect `adb logcat` for the native fatal exception; JS error boundaries cannot catch process-level native crashes.
