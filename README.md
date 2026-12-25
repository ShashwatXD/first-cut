# First Cut

Pick a video and make your first trim in about 30 seconds. A Flutter concept app for iOS and Android.

## Run it

```sh
flutter pub get
flutter run --dart-define-from-file=dev_config.json
```

## How it works

1. Pick a video from the gallery. There is no login.
2. Frames from the video fill the timeline one by one.
3. Drag the edges to trim. The preview follows your finger.
4. Tap **Cut**, and the kept part plays in a loop.

The cut is only a start time and an end time. The app does not save a new video file yet.

## Structure

```
lib/
  config/       AppConfig, values injected at build time
  design/       colours, spacing, sizes, motion, text styles, theme
  navigation/   routes and go_router setup
  providers/    Riverpod state, all exported from providers.dart
  storage/      PreferenceUtils: get, set and remove saved values
  features/
    welcome/    pick a video
    editor/     preview and timeline
```

## Decisions

- **Riverpod** keeps the trim and playback logic out of the widgets.
- **One seek at a time:** a fast drag jumps to the newest position and drops the old ones, so the preview does not lag behind.
- **`dev_config.json`** is compiled into the app through `AppConfig`. It must never hold a secret.

## Test

```sh
flutter analyze
flutter test
```
