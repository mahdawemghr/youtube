# Progress

## 2026-12-22
- Interview done (platform, login, downloads, UI fidelity). Scouted project. Plan drafted; awaiting user approval. No code edited.

## 2026-12-23
- Built all phases; analyze clean, 7 unit tests pass, debug APK builds.
- Live check OK: search, watch details, comments, channel. Streams blocked (bot check), so playback/downloads unverified.
- User will test; do not run on the Android emulator.
- Phone test: browsing works; playback fails with the bot-check message, download sheet spun forever.
- Added a 20 s limit and error text for stream requests; analyze, 7 tests and APK build pass (not device-tested).
- Playback still unfixed. Visitor-ID test in the player request was blocked by the permission check.
- Permitted test ran: with a visitor ID, androidVr, androidSdkless and ios all still return LOGIN_REQUIRED. Playback unfixed.
- Phone, Wi-Fi and mobile data: no video plays. Fixed misleading error texts only. Will not work around the bot check.
- Switched to the official embedded player (user approved). Verified it plays in the desktop browser; app not device-tested.
- Added Watch here (YouTube's watch page in app) for blocked videos and autoplay skip; not device-tested. Declined Snaptube-style stream extraction.
- Blocked videos the user chose now open YouTube's watch page automatically; added fullscreen, a loading bar and app-link handling there. Not analyzed, built or device-tested yet.
- Auto-open change checked: analyze clean, 6 tests pass, flutter clean + release build OK. Not device-tested.
- Account import: runs after sign-in, shows a per-list report (signed out / unreadable / HTTP error). Cause of empty import unknown.
- Rebuilt as Playloop (fake data, open films). YouTube version backed up to ../noadtube-youtube-version.tar.gz. Not device-tested.
- Project folder renamed noadtube -> youtube at the user's request.
