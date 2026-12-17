# Phase 4A native Android build

- Expo SDK 54 uses react-native-webrtc 124.0.6 and @config-plugins/react-native-webrtc 13.0.0.
- The WebRTC config plugin requires a custom native build; Expo Go is not supported.
- Android permissions: RECORD_AUDIO and MODIFY_AUDIO_SETTINGS.
- Audio-only media capture is configured with video disabled.
- Free public STUN endpoints are development defaults only. Production requires a TURN relay configured through secure runtime configuration; no paid credentials are committed.
- Incoming call notifications are foreground Realtime only in this phase. Background push requires EAS project setup and a trusted server-side push sender.
