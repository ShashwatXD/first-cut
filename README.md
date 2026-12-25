# First Cut

Pick a video and make your first trim in about 30 seconds. A Flutter concept app for iOS and Android.

## Run it

```sh
flutter pub get
flutter run --dart-define-from-file=dev_config.json
```

## How it works

1. Log in with only a name, then answer three short questions. They are saved on the phone, and the home screen uses them. Log out from the menu on your name in the drawer to see this again.
2. Pick a video from the gallery. Its first frame appears in the box. Write which part to keep, or tap ✦ to let Gemini improve what you wrote. Then send.
3. Frames from the video fill the timeline one by one.
4. Drag the edges to trim. The preview follows your finger.
5. Or write what to keep or remove in the box under the timeline. Gemini looks at one frame per second and calls the same editing functions as your finger. It tells you what it kept and why, and suggests two next requests.
6. Each prompt that changes the cut is saved as a chat. Open the newest one again from **Projects** in the side menu.
7. Tap **Cut** to get a real video file, then share it or save it to the phone. Gemini can then choose its best frame as a thumbnail. The thumbnail is not saved yet.

The edit is only a list of times, and the original video is never changed. **Cut** makes a new MP4 in the original size, with Media3 Transformer on Android and AVFoundation on iOS. On iOS, saving is in the share sheet. The save button on Android needs Android 10 or newer.

## Structure

```
lib/
  api/          ApiClient, shared by both parts below
    llm/        Gemini: LlmService sends, LlmRepo builds and reads
    backend/    BackendService for our own server, not used yet
  config/       AppConfig, values injected at build time
  models/       the app's data. VideoEdit is the cut, all exported from models.dart
  export/       VideoExporter, the bridge to the Kotlin and Swift code
  tools/        the edits that Gemini can call
  design/       colours, spacing, sizes, motion, text styles, theme
  navigation/   routes and go_router setup
  providers/    Riverpod state, all exported from providers.dart
  storage/      PreferenceUtils for settings, SecureStorageUtils for the API key
  widgets/      shared widgets, all exported from widgets.dart
  features/
    login/      ask for a name
    onboarding/ greeting and three questions
    welcome/    pick a video
    editor/     preview, timeline and prompt
    drawer/     side menu on the home screen
    settings/   add or remove the Gemini key
```

## Decisions

- **Riverpod** keeps the trim and playback logic out of the widgets.
- **One seek at a time:** a fast drag jumps to the newest position and drops the old ones, so the preview does not lag behind.
- **`dev_config.json`** is compiled into the app through `AppConfig`. It must never hold a secret.
- **Bring your own key:** you add your Gemini key in Settings. It stays in the phone's secure storage and is never in the code.
- **Frames, not the full video:** Gemini gets a few small frames with their times. This is fast and cheap, but it cannot hear the audio.

## AI limits

- **Only two edits:** Gemini can call `keep_parts` and `remove_part`. They change a list of times, never the original video.
- **All or nothing:** a wrong answer changes nothing. Gemini gets the reason and one more try.
- **Tokens:** frames are sent in low resolution, each answer has a length limit, and one day can use `AI_TOKEN_LIMIT` tokens. Settings > Usage shows how many are left. This is the app's own limit, not the balance of the Gemini account.
- **Small model:** improving a prompt and choosing a thumbnail use `GEMINI_SMALL_MODEL`, which is cheaper. A thumbnail looks at no more than 12 frames.
- **Stop:** the stop button ends the request and ignores a late answer.

## Test

```sh
flutter analyze
flutter test
```

## Icons

All icons come from [Phosphor](https://phosphoricons.com) (MIT). Use them through `AppIcons`.

## Photo credits

The onboarding uses four CC0 photos from Wikimedia Commons:
[surfer](https://commons.wikimedia.org/wiki/File:Surfer_surfing_the_wave_(Unsplash).jpg) by Austin Neill,
[iced coffee](https://commons.wikimedia.org/wiki/File:The_Coffee_life_(Unsplash).jpg) by Linda Xu,
[skateboard](https://commons.wikimedia.org/wiki/File:Skateboarder%27s_Studio_(Unsplash).jpg) by Koichi Nakajima and
[skate jump](https://commons.wikimedia.org/wiki/File:Skateboard_Tricks_(Unsplash).jpg) by Hector Bermudez.
