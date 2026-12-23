# Playloop

A video platform app built with Flutter, Android first. It is a portfolio project: the channels, view counts and comments are invented, everything is stored on the phone, and the footage is Blender Foundation open film work. It is not affiliated with any video service.

## Features

- Home feed with categories, search in English and Arabic, channels, subscriptions, notifications
- Player with quality and speed choice, gestures, fullscreen, a mini player that the watch page collapses into
- Background audio with notification and lock-screen controls, picture-in-picture
- Downloads with a quality picker and offline playback
- History with resume, likes, watch later, playlists, comments
- Demo profiles with separate libraries, video upload from the phone
- Dark and light themes, Arabic with right-to-left layout

## How it is built

| Path | Contents |
|---|---|
| `lib/data` | Sample catalogue, SQLite database (drift), downloads, thumbnails |
| `lib/player` | Playback state (Riverpod) and the Android media session |
| `lib/ui` | Screens, player and widgets |
| `android/.../MainActivity.kt` | Picture-in-picture, frame extraction, file picking |

Libraries: Riverpod, drift, media_kit, audio_service, dio.

## Run

```sh
flutter pub get
flutter run
flutter test
flutter build apk      # build/app/outputs/flutter-apk/
```

After changing `lib/data/database.dart`: `dart run build_runner build`.

## Limits

- Sample videos stream from public hosts, so playback needs a connection unless downloaded.
- A download stops if Android closes the app.
- There is no server, so accounts, comments and uploads stay on one phone.

## Credits

Big Buck Bunny, Sintel and Tears of Steel © Blender Foundation, [CC BY 3.0](https://creativecommons.org/licenses/by/3.0/).
