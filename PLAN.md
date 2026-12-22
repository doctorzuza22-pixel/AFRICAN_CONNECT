# African Connect — Master Plan

**Status:** Official product scope and phased delivery plan  
**Product:** African Connect (AC)

## Vision

Africa-first communication, community and business platform. Messaging at the centre. Not a Facebook feed, not a basic WhatsApp copy.

## Official logo

Use the one official AC logo supplied by the founder everywhere:
- App icon
- Splash screen
- Login screen
- App header

Do not redesign the logo, change its shape, substitute a teal/green placeholder, or alter its identity. Keep it centred and properly sized.

## Main navigation

Exactly five bottom-navigation destinations:
1. Chats
2. Calls
3. Communities
4. Discover
5. Profile

There is no Updates tab.

## Full feature plan

### 1. Chats
- One-to-one conversations
- Group conversations
- Contact discovery
- Conversation search
- Unread message counts
- Message timestamps
- Voice notes with duration
- Sender names in group conversations
- Sent and read ticks
- Realtime messaging
- Persistent message history
- Email login
- Profile photos

### 2. Calls
- Voice calls
- Video calls
- Call history

**Delivery phases:** Phase 4A voice calling; Phase 4B video calling.

### 3. Communities
- African community groups
- Local community groups
- Community discovery
- Group conversations

### 4. Discover — business directory
- Searchable business directory
- Discovery by country and local area
- Business profiles
- Support for informal traders
- Support for SMEs
- Support for established brands, including Jet, Pep and Bash
- Tiered business verification:
  - Informal
  - SME
  - Registered
  - Established
- Country-aware experience, starting with:
  - South Africa
  - Ghana
  - Zimbabwe
- Expand to other African countries later

### 5. Discover — categories
Listings and discovery first:
- Marketplace / shopping
- Services
- Health
- Music
- Cars
- Property

### 6. Profile
- Account
- Settings
- Privacy
- Identity verification
- Business verification
- Verification must be tiered by country and business size

### 7. Design and navigation rules
- Messaging-first experience
- Clean, professional design
- Every secondary screen has a back arrow
- Android system back navigation works
- Preserve screen state when navigating back
- Respect Android status-bar safe area
- Respect Android bottom-navigation safe area

### 8. Technology and platforms
- Android first
- iOS later
- Expo / React Native
- Supabase
- Real authentication
- Realtime functionality
- Secure Row Level Security (RLS)

## Delivery phases

### Phase 1 — DONE
- Authentication
- Profiles
- One-to-one realtime chat
- Supabase
- APK

### Phase 2 — DONE
- Group chats with sender names
- Voice notes: record, upload, play and show duration
- Sent/read ticks
- Unread counts
- Conversation search
- Contact discovery from real profiles
- Realtime and persistent chat history


### Phase 2.5 — Profile & Personalisation (NOW)

- Full profile editing:
  - Profile photo and cover photo
  - Full name and username
  - Profession / occupation
  - Bio
  - Country, Province/State and Town/City (no full house address)
  - Optional phone number
  - Optional business name
- Save profile fields to Supabase `profiles` with owner-only write RLS.
- Show profession and town/city on the owner's profile and public profile views.
- Settings → Appearance:
  - Dark mode, Light mode and System default
  - Theme colours: Default, Pink, Blue, Purple, Green and Gold
  - Apply theme to headers, buttons, active tab, sent message bubbles and ticks
  - Persist appearance choices per user in Supabase and restore on app open
- Chat wallpaper:
  - One wallpaper for all chats
  - Per-conversation wallpaper override
  - Select from phone gallery or built-in African pattern wallpapers
  - Preview before applying; remove/reset options
  - Persist choices per user; private storage for uploaded wallpaper images
- Fix Chats screen branding and text issues:
  - Use the exact founder-supplied AC logo asset, without redesign or placeholder
  - Show the full “Stay close to your people” subtitle
  - Improve search placeholder contrast
- Preserve the five existing bottom-navigation destinations and their order. Do not add tabs.
- Keep Communities, Discover and Calls unimplemented until their scheduled phases.

### Phase 3
- Communities
- Discover business directory

### Phase 4
Discover category listings:
- Marketplace / shopping
- Services
- Health
- Music
- Cars
- Property

### Phase 4A — DONE (version 0.4.0)
- One-to-one voice calls and call history.

### Phase 4B — FINAL FEATURE PHASE (version 0.5.0)
- One-to-one video calls in direct chats only.
- Remote video full screen and local camera preview.
- Mute, speaker, camera on/off, front/back camera switch, end call and connected timer.
- Incoming video call accept/decline, ringtone and vibration while the app is open.
- Explicit camera and microphone permission explanations.
- Reuse WebRTC and private Supabase Realtime signalling; `calls.call_type` distinguishes voice and video history.
- Communities RLS recursion fix using private-schema `SECURITY DEFINER` membership helpers with pinned empty search paths.
- Dark-mode fixes for Direct chat / New group toggles, chip and toast contrast; full-width category labels and business-photo label.
- Add Sunset Orange, Royal Purple, Ocean Blue, Rose Pink, Emerald Green, Crimson Red and Turquoise themes; persist per user.
- Preserve the original uncropped logo on black splash and login screens with contain sizing and safe padding.
- No group calls. Background incoming-call push and production TURN relay remain launch-readiness work, not guaranteed in this phase.

### Phase 5 — RESERVED
- No additional feature scope before launch polish.

## Later only — not part of current build
- Payments
- Delivery
- Advertising
- Encryption

Do not build these later-only items during the current phases.

---

This file is the master scope baseline for African Connect. Do not add features that are not listed here without the founder explicitly approving a change to this plan.


## Phase 2.5 — Design and accessibility polish (version 0.2.7)

### Fixed black header and theme accent
- Use a permanent pure-black (#000000) top header on authentication, main, chat and secondary screens in both Light and Dark modes.
- Centre and enlarge the existing official AC logo in the main app header; retain the exact founder-supplied asset without redrawing or recolouring it.
- Add a full-width 3–4px accent line directly beneath the header. The line follows the selected Default, Pink, Blue, Purple, Green or Gold theme.
- Keep Android status-bar time, battery and system icons light/white against the black header.
- Apply the selected theme colour to search borders, buttons, active navigation, message bubbles, delivery/read ticks and links.

### Contrast and readable text
- Maintain high-contrast headings, labels, placeholders, helper text and links on every authentication and signed-in screen in Light and Dark modes.
- Dark-mode text must not inherit dark foreground colours from shared styles. Search placeholders and icons remain readable.

### Accessibility — text size
- Settings → Accessibility → Text size: Small, Default, Large and Extra Large.
- Include an immediate live preview and persist the selected size per signed-in user in `user_preferences.text_size`.
- Respect Android system font scaling in addition to the in-app size setting.
- Scale messages, chat lists, profiles, settings, buttons and bottom-navigation labels.
- Keep controls flexible and wrapping so Extra Large text does not overlap or clip.

### Chats visual polish
- Theme-coloured search outline and readable placeholder.
- Empty Chats state uses a subtle AC / African-inspired pattern treatment and a theme-coloured “Find people” action.
- Active bottom-navigation icon and label use the selected theme colour; inactive items remain muted grey.

**Build boundary:** This is a design/accessibility-only maintenance build. Do not implement Communities, Discover or Calls functionality, and do not alter the official logo asset.

## Phase 3A — Communities only (version 0.3.0)

**Scope lock:** implement Communities only. Do not implement Discover or Calls functionality. Preserve the five bottom navigation destinations in this exact order: Chats, Calls, Communities, Discover, Profile. Keep the black header, selected-theme accent line, existing official AC logo asset, dark/light mode and global text-size accessibility.

### Community discovery and creation
- Communities screen: My Communities, Discover Communities and search.
- Create form: name, photo, description, category, country, province, town, Public or Private.
- Categories: Local Area, Church, School, Stokvel, Sports, Business, Music, Youth, Family and Other.
- Require profile photo and town before creation; maximum 3 communities created per user initially; creator is admin.
- `is_official` is owner-managed manually in Supabase only. It is never client-writable. Display its badge beside the name when true.
- Public communities join instantly. Private communities create pending requests for admin approval/rejection. Members can leave.

### Membership and moderation
- Show active member list and count. Admins can approve/reject requests, remove regular members and pin an announcement.
- Include Report community. Discover filters: name, category, town and province.
- African-inspired empty states, theme-colour actions, dark/light mode and text-size accessibility.

### Community conversations
- Each community has a dedicated group conversation reusing existing conversations, conversation_members and messages.
- Preserve sender names, voice notes, sent/read ticks, persistent history and realtime updates.
- Private community messages require active community membership. Pending requests have no conversation membership.

### Supabase
- Add communities, community_members and community_reports with RLS.
- Secure create/join/leave/request review/member removal/pinned announcements through database RPCs.
- Admin-only community updates. Owner manually sets is_official in Supabase.
- Dedicated community-photos bucket with per-user upload folder policy.

### Explicit exclusions
- No Discover directory/listings or Calls implementation in this phase.
- Do not alter the official logo or reorder/remove bottom navigation destinations.
- Preserve Phase 2.5 black header, theme accent line, appearance settings and accessibility.

## Phase 3B — Discover business directory only (version 0.3.1)

**Scope lock:** implement the Discover business directory only. Do not implement Calls, voice calls, video calls or call history. Preserve the five bottom navigation destinations and their exact order: Chats, Calls, Communities, Discover, Profile. Keep the black header, selected-theme accent line, official AC logo asset, dark/light mode and text-size accessibility.

### Discover directory
- Search by business name, profession/service, town and province; multi-word searches match across fields.
- Categories: Retail, Salon/Barber, Food, Transport, Builder/Plumber/Electrician, Mechanic, Church, School, Health, Stokvel/Finance, Farming and Other Services.
- Featured businesses and Near my town sections, populated only from real listings.
- No fabricated real-world businesses or fake seed records. Start with an empty directory; future development samples must be unmistakably labelled Sample.

### Business profiles and actions
- Photo/logo, name, category, description, town/province, phone, WhatsApp number, opening hours and verified badge.
- Message in app, phone dialler, WhatsApp link, native Share and Report listing.
- Owners can edit/delete their own listing. Creation requires profile photo and town; maximum 2 listings per user.
- is_verified is manually controlled in Supabase by the project owner only. Clients cannot self-verify.

### Supabase
- businesses table: public read, owner-only update/delete; create_business_listing RPC enforces profile eligibility and listing limit.
- business_reports table and public business-photos bucket with uploader-folder restrictions.
- No fake business seed data.

### Design and accessibility
- Preserve official logo, black header, theme accent line and five-tab navigation.
- African-pattern empty state, theme colours, dark/light mode and in-app/system text scaling.
- Calls remains a placeholder and is not implemented in this phase.


## Phase 4A — One-to-one voice calls only (version 0.4.0)

**Scope lock:** direct one-to-one voice calls only. No video calls, group calls, payments, monetisation or creator payouts. Preserve official logo, black header, theme accent, five-tab navigation order, dark/light mode and text-size accessibility.

- Calls tab: incoming, outgoing, missed and declined history with peer photo/name, timestamp and callback to a one-to-one chat.
- One-to-one chat header voice-call action; disabled in group/community chats.
- Incoming/outgoing call UI, accept/decline/end, mute, speaker route, timer, microphone permission explanation and foreground vibration/ringtone.
- 30-second no-answer timeout; persist busy, declined, missed, ended and failed states; add a chat system-style call event.
- WebRTC audio only (video disabled), free public STUN endpoints. Supabase Realtime private Broadcast carries offer/answer signalling; calls table stores history/status.
- **Production requirement:** public STUN alone is insufficient on many mobile carrier/Wi-Fi NATs. A TURN relay is needed for reliable production connectivity. No paid TURN credentials or secrets are hardcoded; configure securely later.
- Incoming calls work while app is open. Background push is not enabled in this build: it needs an EAS project ID, device push-token registration and a trusted server-side Expo Push sender; do not claim guaranteed background wake-up.
- Native Android build required; Expo Go does not include WebRTC native code. Android microphone/audio-routing permissions are added through app config.
- No audio recording or storage.

**Supabase:** calls table, caller/receiver-only RLS, caller insert, participant status updates, and private Realtime topic authorization for call participants and each user's inbox.

**Excluded:** video/group calls, payments, ads, subscriptions and creator payouts.


## Phase 4B — Final feature phase (version 0.5.0)

**Scope lock:** combine the Communities RLS hotfix, dark-mode and layout fixes, theme expansion, logo/splash sizing, and one-to-one video calling in one Android build. Preserve the official supplied logo, black header, theme accent line, five-tab navigation order, dark/light mode and accessibility text scaling.

### Critical fixes
- Break the mutual `communities` / `community_members` RLS recursion with private-schema `SECURITY DEFINER` membership, pending-member, admin and public-community helpers; pin `search_path = ''` and grant execution only to authenticated users.
- Verify My Communities and Discover Communities policies no longer query each other recursively.
- Dark-mode Direct chat / New group segmented controls: selected theme fill, unselected dark surface, theme border and readable labels.
- Audit theme-sensitive chips, toasts, surfaces and dialogs; no unintended white controls in dark mode.
- Category chips retain their full labels and wrap or scroll rather than truncating; business photo/logo prompt wraps.
- Add seven named themes and persist the user's selection through `user_preferences.theme_color`.
- Use the existing original logo asset unchanged, contained on black with safe padding on splash and login screens.

### Video calling
- Direct one-to-one video call action beside voice call in chat header; disabled for groups and community chats.
- WebRTC audio/video, remote video full screen, local preview, mute, speaker, camera on/off, front/back camera switch, end call and timer.
- Incoming video call accept/decline, ringtone and vibration while the app is open.
- Android camera and microphone permission prompts with purpose explanations; iOS usage descriptions included for later iOS build.
- Reuse private Supabase Realtime signalling and the existing `calls` table; `call_type` differentiates voice and video history.
- Group calls are deferred. Background call push, TURN relay and two-device network validation remain launch-readiness tasks.


## Phase 5 — Launch polish and official African Connect identity (version 0.6.1)

**Scope lock:** launch readiness only. No payments, no group calls and no new social features.

- Expo push-token registration, user-owned `push_tokens` rows protected by RLS, webhook-driven push sender for new messages and incoming one-to-one voice/video calls, and notification tap routing. Supabase migrations: `0017_phase_5_launch_readiness`, `0018_enforce_user_blocks_for_messages_and_calls`, `0019_block_enforcement_call_policy`.
- Owner must link the EAS project, configure Firebase FCM v1 credentials and create Supabase Database Webhooks; see `LAUNCH.md`.
- TURN credentials are issued by an authenticated Edge Function from server-side secrets. STUN remains the fallback when TURN is not configured.
- Official app identity: African Connect display name, slug `african-connect`, deep-link scheme `africanconnect`; Android package and iOS bundle identifier `com.africanconnect.app`; app version 0.6.1 and Android versionCode 10. Preserve the supplied official logo/icon artwork unchanged; keep the black header and selected-theme accent line.
- In-app Privacy Policy and Terms draft screens with POPIA principles; report/block actions; authenticated account-deletion endpoint.
- GitHub Actions produces APK and AAB artifacts. AAB signing / Play App Signing must be verified by the owner before Play upload.
- `LAUNCH.md` contains owner setup, Play Store checklist, screenshot list, Data safety guidance and real-device test plan.
- **Launch gates still requiring owner action:** legal review and public URLs, Firebase/EAS credentials, Supabase function/webhook deployment, TURN credentials, Play Console signing, two-device background push tests and cross-network call tests.


## Version 0.6.2 — startup crash recovery (maintenance release)

- No new features. Status updates are explicitly deferred and are not included in this release.
- Preserve the pre-Status 0.6.1 feature set and official `com.africanconnect.app` Android identity.
- Correct Android splash logo sizing with contain mode, 180dp image width and black background.
- Add a React render error boundary, fatal JavaScript error recovery UI and on-device startup diagnostics.
- Guard notification handler initialization and Supabase session restoration; record failures without exposing credentials.
- Release version 0.6.2, Android versionCode 12.


## Phase 6 — Status + African emoji/sticker pack (version 0.7.0)

**In progress — do not begin Phase 7 until the founder tests this build and explicitly says continue.**

- Preserve app name African Connect, slug, scheme, package/bundle ID `com.africanconnect.app`, auth, one-to-one and group chat, voice notes, communities, Discover, one-to-one voice/video calls, themes and five-tab navigation.
- Chats receives a Status strip with My Status first and other people's updates; unseen and viewed ring states; status create flow for text, photo, video (60-second limit) and voice (60-second limit).
- Status media is uploaded to the private `status-media` bucket. Status tables and storage objects use RLS. Status privacy defaults to My chats only; hidden-user exclusions, mute records, reactions, views, sharing records and 24-hour expiry are included.
- Status reply creates a direct chat message with quoted Status text and source reference.
- Add African emoji/sticker picker with recent/favourites saved per user, search, African animal/food/place/culture collections and all 54 African country flags. Sticker selections can be sent in chat.
- Version 0.7.0; Android versionCode 13.
- Remaining release gates: complete visual/device verification of Status viewer gestures, share/forward controls, reaction/viewer detail, sticker overlays and expiry file cleanup; confirm automatic 24-hour Storage cleanup is deployed; verify chat voice notes and calls on a physical device. Do not mark those items complete until tested.

**Supabase migrations (ordered):**
1. `0020_phase_6_status.sql` — status tables, profile privacy fields, chat quote fields, private bucket and RLS.
2. `0021_phase_6_status_expiry_schedule.sql` — pg_cron + pg_net schedule to invoke the expiry Edge Function every 15 minutes.

The connected database has migrations 0001–0019 already applied, and migrations 0020, 0021 and 0022 are now applied. All five new public Status tables have RLS enabled. The private `status-media` bucket has 50 MB object limits and read/write/delete Storage policies. Edge Function `expire-statuses` is deployed and the scheduled job `ac-expire-statuses-every-15-minutes` is active.

**Remaining acceptance checks:** physical-device clean install and upgrade, voice note/call regression, viewer gestures and timing, community-post sticker picker, movable/resizable status sticker overlays, and original custom transparent sticker artwork. Keep Phase 7 blocked until Phase 6 is tested and these gaps are addressed.


## Phase 0.7.2 — offline, AI foundations and AC Radio (in progress)

### Implemented in source
- Login already retains password visibility toggle and honest password-reset notice; the create-account prompt remains one line. Existing dark/light theme and black header are preserved.
- Added a persistent per-user local cache helper and a text-message retry queue. Text sends use stable client_message_id values and a unique database index to prevent duplicate delivery on retry. Queue flushes when network returns.
- Discover now has entry points for AI Business Helper, AC Radio and AI Camera preview.
- AI Business Helper calls a signed-in Supabase Edge Function. Without OPENAI_API_KEY, or when offline/provider fails, it saves a manual draft on-device; no generated facts are fabricated.
- AI Camera V2 provides local vibe preview overlays (Clean AI, Golden, Kasi Pop), before/after preview and intensity controls. It does not yet export a baked filter image. Business Pro background removal is explicitly Coming soon until a server-side image provider is configured.
- AC Radio listener playback reads approved songs only, supports genre selection, play/pause/skip, likes and reports. Empty channels are honestly shown when no approved songs exist.
- Added radio catalogue, artist, likes, reports, plays, ad tables and private audio/public cover storage policies. New song submissions are pending by default. Admin moderation Edge Function requires AC_RADIO_ADMIN_USER_IDS and service role secret; approval is manual while no fingerprint provider adapter is configured.

### Supabase migration and secrets
- Apply supabase/migrations/0023_phase_072_offline_radio_ai.sql after 0022.
- Deploy ai-business-helper with OPENAI_API_KEY (optional) and OPENAI_MODEL (optional).
- Deploy radio-moderation with AC_RADIO_ADMIN_USER_IDS (comma-separated auth user UUIDs) and SUPABASE_SERVICE_ROLE_KEY (Supabase provides URL/anon vars). Never ship service role or provider secrets in the app.
- Optional future fingerprint provider secrets: ACRCLOUD_ACCESS_KEY and ACRCLOUD_ACCESS_SECRET. The adapter is not implemented; keep all songs on manual review until it is.

### Explicitly not complete
- Offline cache currently stores chats, communities, businesses and selected conversation messages; message queue covers text only. Voice notes, status uploads and business photo uploads are not yet queued. No automated kill/reopen airplane-mode test has been run.
- AI Business Helper generates a preview and can populate existing business form fields, but it does not yet persist category/service/tags/caption in the business record. Existing create_business_listing still enforces profile requirements and listing limits.
- AI Camera preview overlays are not baked/exported to a new image; Poster templates, Pro background removal, undo/export, and credits are not implemented.
- AC Radio artist upload, MP3 metadata/hash extraction client, fingerprint adapter, admin moderation UI, artist profiles/chat/book actions, ads insertion every three songs, and boost checkout/activation UI are not implemented. Radio ad tables are schema foundations only; no real payments exist.
- No end-to-end device QA or airplane-mode kill/reopen test has been run. This phase remains in progress pending migration, environment setup and remaining client flows.
