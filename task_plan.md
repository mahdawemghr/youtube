# Task Plan: noadtube (ad-free YouTube client, Flutter, Android first)

## Goal
Third-party YouTube client with YouTube-identical layout/behavior (own name/logo), no ads, background audio with notification controls, PiP/popup player, downloads with quality picker (up to 4K), real Google login to import/export history, likes, subscriptions. No Shorts tab (Shorts only via pasted/shared URL). No own backend.

## Decisions (approved by user)
- Android first, portable code for iOS/desktop later
- Own logo/name, same layout and behavior as YouTube
- Real Google login (cookie based, experimental); local DB on device
- Download picker offers all available qualities (4K/2K/1080p...)
- Mode: Full (squad)

## Current direction (2026-12-23, approved by user): portfolio video app with fake data
Replaces everything above. Own name, logo and artwork. No YouTube connection, no Google sign-in. Data is local and fake;
videos are openly licensed (credited). Arabic/RTL, dark and light. No live, no payments, no Shorts.

## Phases
1. Sample video sources checked, packages added: `code written, not device-tested`
2. Fake catalogue + database (channels, videos, comments, profiles), remove YouTube code: `code written, not device-tested`
3. Browse: home with chips, search, channel, subscriptions, notifications: `code written, not device-tested`
4. Player: quality, speed, mini player, watch page, comments, likes: `code written, not device-tested`
5. Downloads (quality picker, offline), background + notification controls, PiP: `code written, not device-tested`
6. Library, pretend sign-in/profiles, upload from phone, settings, Arabic: `code written, not device-tested`
7. Tests, flutter clean + flutter build apk, README for CV: `code written, not device-tested`

## Next Step
User installs the release APK and reports what fails.

## Errors Encountered
| Error | Attempt | Resolution |
|-------|---------|------------|
| Library search parser crashes | live check | Own parser over the JSON API |
| Player endpoint: LOGIN_REQUIRED bot check from this network | 3 clients | Not bypassed; clear error message; unverified |
| permission_handler needs compileSdk 37 | build | Removed, native permission request |
