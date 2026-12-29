# First Cut

Pick a video and make your first trim in about 30 seconds. A Flutter concept app for iOS and Android.

## Run it

```sh
flutter pub get
flutter run --dart-define-from-file=dev_config.json
```

## How it works  
  
Demo - https://drive.google.com/file/d/1b1k0QB6Jv8oRylTaA7GBwJ5cmA85iKgR/view?usp=drive_link

To follow one request from start to end, read [example.md](example.md).

```mermaid
flowchart TD
    A[Pick a video] --> B[Editor]
    B -->|split, trim, drag| D[keepParts]
    B -->|write a request| C[Gemini watches the video]
    C -->|question| R[Reply in the chat]
    C -->|tool call| V{Valid?}
    V -->|no, one more try| C
    V -->|yes| D
    D --> T[Timeline: a list of times]
    T -->|preview, undo, edit again| B
    T -->|export| E[New MP4]
    E --> S[Share or save]
```

Gemini has several [tools](#ai-tools), and your finger has its own gestures. Every edit from both ends in one Dart function, `keepParts`, so all follow the same rules.

1. Log in with only a name, then answer three short questions. They are saved on the phone, and the home screen uses them. Log out from the menu on your name in the drawer to see this again.
2. Pick a video from the gallery. Its first frame appears in the box. Write which part to keep, or tap ✦ to let Gemini improve what you wrote. Then send.
3. Frames from the video fill the timeline one by one.
4. Edit by hand: split, delete, trim, hold and drag a clip to a new place, and add an effect or a transition. **+** after the last clip adds another video, up to 5 videos and 5 minutes in one project. Pinch the timeline to zoom. Or ask Gemini, for the whole video or for the clip you tapped.
5. Or write what to keep or remove in the box under the timeline. Gemini watches and hears the video, and calls the same editing functions as your finger. It tells you what it kept and why, and suggests two next requests. It can also just answer a question. Tap the arrow on its message to open the whole chat, with the tools it used.
6. Each video is a project, saved with its prompts and its cut. **Projects** in the side menu starts a new one or opens the newest one.
7. Tap **Export** to get a real video file, then share it or save it to the phone. Gemini can then choose its best frame as a thumbnail. The thumbnail is not saved yet.

The edit is only a list of times, and the original video is never changed. **Export** makes a new MP4 in the size of the first video, and fits the others inside it, with Media3 Transformer on Android and AVFoundation on iOS. On iOS, saving is in the share sheet. The save button on Android needs Android 10 or newer.

## Built for a phone

- **Export runs on the phone:** Swift with AVFoundation on iOS, Kotlin with Media3 on Android. No server is needed.
- **Big files:** the app passes file paths, and the upload reads the video in small pieces, so the whole video is never in memory.
- **You can leave the app:** on iPhone it asks for extra time to finish, and a notification says when the cut is ready. It shows only when the app is not in front.
- **Touch:** drag, trim and pinch with your finger, with haptics. With Reduce Motion on, the animations are off or shorter.
- **One undo:** an edit by hand and an edit by Gemini share the same history.

## Structure

```
lib/
  api/          ApiClient, shared by both parts below
    llm/        Gemini: LlmService sends, LlmRepo builds and reads
      tools/    everything that Gemini can call, and the handler that runs it
    backend/    BackendService for our own server, not used yet
  config/       AppConfig, values injected at build time
  models/       the app's data. VideoEdit is the cut, all exported from models.dart
  export/       VideoExporter, the bridge to the Kotlin and Swift code
  notifications/ WorkNotifier, tells the user about work in the background (iPhone)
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
- `dev_config.json` is compiled into the app through `AppConfig`. It must never hold a secret.
- **Bring your own key:** you add your Gemini key in Settings. It stays in the phone's secure storage and is never in the code.
- **The video itself goes to Gemini:** it is uploaded with the Gemini Files API, once for each visit to the editor. With several videos, Gemini gets all of them, numbered. With each request it also gets the clips, the selected clip, the playhead and the last undo, with the times on the screen and in the original video. Gemini sees one frame per second and hears the audio, for about 100 tokens per second. Google deletes the file after 48 hours.

## AI tools

All of them are in one list, `aiTools` in `lib/api/llm/tools/ai_tools.dart`.

| Tool | What it does |
|---|---|
| `keep_parts` | Sets the whole cut: which parts of which video, their order, effects and transitions. So it also splits, trims and moves clips |
| `remove_part` | Removes one part and closes the gap |
| `explain_edit` | Says what was kept and why, and suggests two next requests. Comes with an edit |
| `reply` | Answers a question, or says why an edit is not possible. Changes nothing |

Do not mix up the tool `keep_parts` with the Dart function `keepParts`. The tool is one thing that Gemini can call. The function checks and applies every change: both editing tools, and split, trim, delete, move, effect and transition by hand.

## What Gemini gets

1. The videos, each with a number. They are uploaded once, but count as tokens in every request.
2. The last 6 messages with their tool calls, up to about 1,500 tokens.
3. The clips in the cut now, the selected clip, the playhead, and if the last AI edit was undone.
4. The new request.

## AI limits

- **Only these tools:** Gemini can do nothing outside the table above. The tools change a list of times, never the original video.
- **All or nothing:** a wrong answer changes nothing. Gemini gets the reason and one more try.
- **Tokens:** each answer has a length limit, and one day can use `AI_TOKEN_LIMIT` tokens. Settings > Usage shows how many are left. This is the app's own limit, not the balance of the Gemini account.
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
