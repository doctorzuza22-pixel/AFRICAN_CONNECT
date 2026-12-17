# African Connect

**Africa-first communication, community and business platform.** Messaging is at the centre. African Connect is not a Facebook feed or a basic WhatsApp copy.

## Official brand

The original founder-supplied AC/Africa logo is stored at `assets/ac-logo.png` and used for the app header, sign-in screen, launcher icon and splash screen. Do not redraw or replace it with a placeholder.

## Current Android app

Expo / React Native / TypeScript. Android first; iOS later. Backend: Supabase.

### Implemented in Phase 1 and Phase 2

- Email and password authentication through Supabase Auth.
- Supabase-backed profiles and profile photos.
- One-to-one and group conversations created from real registered profiles.
- Persistent message history and realtime message delivery.
- Group sender names.
- Voice-note recording, private upload, playback and duration.
- Sent/read ticks and per-conversation unread counts.
- Search across conversations and discovery of registered profiles.
- Five bottom-navigation destinations only: Chats, Calls, Communities, Discover, Profile.

### Phase 2.5 — Profile & Personalisation

- Edit profile: profile photo, cover photo, full name, username, profession, bio, country, province/state, town/city, optional phone and optional business name.
- Profession and town/city shown on own and public profile screens.
- Appearance settings: System default, Light mode, Dark mode.
- Theme colours: Default, Pink, Blue, Purple, Green, Gold.
- Per-user appearance preferences persisted in Supabase.
- Global chat wallpaper and per-conversation wallpaper override.
- Gallery wallpaper uploads stored privately; built-in African geometric pattern choices.
- Wallpaper preview and reset controls.
- Safe-area aware top/bottom layout and Android hardware-back handling for secondary screens.

## Delivery phases

- Phase 1 — DONE: authentication, profiles, one-to-one realtime messaging and Android APK.
- Phase 2 — DONE: complete core Chats features.
- Phase 2.5 — CURRENT: profile and personalisation.
- Phase 3 — NEXT: Communities and Discover business directory.
- Phase 4: Discover category listings — Marketplace/shopping, Services, Health, Music, Cars, Property.
- Phase 5: Voice calls, video calls and call history.

Calls, Communities and Discover are not being built as part of Phase 2.5. Payments, delivery, advertising and encryption remain later-only items and are not part of this build.

## Supabase migrations

Migrations are in `supabase/migrations`. Phase 2.5 adds public profile fields, private per-user preferences, a public-read profile-media bucket with owner-only writes, and a private chat-wallpapers bucket with owner-only access. User preferences are protected by RLS and are not publicly readable.

## Build

The GitHub Actions workflow `.github/workflows/android-apk.yml` runs:

```bash
npm install
npx tsc --noEmit
npx expo prebuild --platform android --no-install
cd android
./gradlew assembleRelease
```

The APK is uploaded as the `AFRICAN-CONNECT-APK` workflow artifact. A successful CI build confirms compilation and packaging; physical-device testing is still required for camera/gallery permissions, uploads, audio, and multi-account realtime behaviour.

## Security notes

- Profile writes and user preferences are restricted by Supabase Row Level Security.
- Profile media is publicly readable for profile display; uploads, replacements and deletes are limited to the owning user's folder.
- Chat wallpaper files are stored in a private bucket and accessible only to their owner.
- Never put service-role keys or other server secrets in the mobile app.


## ZuzaChat Phase 5 launch polish (0.6.0)

Android display name: ZuzaChat. Phase 5 adds Expo push-token registration, secure user-owned token storage, webhook-driven push delivery foundations, short-lived TURN credential retrieval with STUN fallback, in-app Privacy Policy / Terms drafts, report/block actions, account deletion endpoint, and APK/AAB CI outputs. See [LAUNCH.md](LAUNCH.md) for owner-only setup and release gates. Firebase credentials, EAS project ID, TURN secrets, Play signing keys and public legal URLs must be supplied by the owner; none are fabricated or committed.
