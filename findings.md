# Findings

- Project is a blank Flutter app (Flutter 3.50.4, Dart ^3.13.5). lib/main.dart only. Linux dev machine: Android + Linux desktop testable; iOS/macOS not.
- No project skills installed; account-synced skills exist but none Flutter-specific yet.
- Risks: YouTube ToS; extraction breaks when YouTube changes; Google login in WebView is experimental; ffmpeg_kit is retired so merge via native MediaMuxer; web needs CORS proxy (out of scope).
- youtube_explode search/watch-page scraping is unreliable; only streams and suggestions use the library now.
- Not built: custom overlay popup (PiP only), captions, playlist import, watch-history write-back, MP3, release signing.
