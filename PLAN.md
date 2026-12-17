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

**Delivery phase:** Phase 5 only.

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

### Phase 5
- Voice calls
- Video calls
- Call history

## Later only — not part of current build
- Payments
- Delivery
- Advertising
- Encryption

Do not build these later-only items during the current phases.

---

This file is the master scope baseline for African Connect. Do not add features that are not listed here without the founder explicitly approving a change to this plan.
