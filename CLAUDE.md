# First Cut

A Flutter app for iOS and Android. The user picks a video and makes their first trim in about 30 seconds.

## Who does what

- **Owner (the user):** makes every product, architecture and package decision.
- **Function agent:** logic, state, video handling, platform code (Swift/Kotlin) and tests for these.
- **UI agent:** screens, widgets, theme, animation and layout.

Stay in your own part. If your work needs a change in the other part, describe the change to the owner and do not make it yourself.

## Ask first

Do not decide these alone. Give 2 or 3 short options, recommend one, then wait for the owner's answer:

- Creating the Flutter project, or any new folder, layer or pattern
- State management, navigation or storage
- Adding, removing or upgrading a package
- Any platform channel, native code or new permission
- The functions and data types that the UI agent will use
- Anything the owner did not ask for

Never start an emulator, a simulator or the app on your own. Do it only when the owner asks.

One yes covers only the thing that was asked. After a yes, build that and nothing extra.

## Decisions

Add a line here only after the owner approves it.

| Date | Decision | Why |
|---|---|---|
| 2026-12-25 | Name is First Cut | Owner's choice |
| 2026-12-25 | Function and UI work are done by separate agents | Owner's choice |
| 2026-12-25 | All design constants live in `lib/design`, and nowhere else | One source of truth |
| 2026-12-25 | All other constants live in a `*_constants.dart` file in the same folder as the code that uses them | Easy to find, no loose constants inside classes |
| 2026-12-25 | go_router, kept in `lib/navigation` | Owner's choice |
| 2026-12-25 | SharedPreferences for storage | Owner's choice |
| 2026-12-25 | `dev_config.json` is injected at build time and read through the `AppConfig` singleton | One place for dev values |
| 2026-12-25 | Riverpod for state | Owner's choice |
| 2026-12-25 | All state lives in `lib/providers`. Screens import only `providers.dart` | One separate layer, one import |
| 2026-12-25 | `appLifecycleProvider` is the only app lifecycle listener | Owner asked for one manager |
| 2026-12-25 | `lib/api/llm` (Gemini) and `lib/api/backend` stay separate and share only `ApiClient`. A service sends, a repo builds requests and reads answers | Owner's choice |
| 2026-12-25 | The user adds the Gemini key in Settings, saved with `flutter_secure_storage` | The key is never in the code or `dev_config.json` |
| 2026-12-25 | Gemini gets timeline frames and a text request, and returns a start and end time | Cheaper and faster than sending the video |
| 2026-12-25 | `http` for network calls | Small, and enough for one API |
| 2026-12-25 | `image_picker` and `video_player` for video | Owner's choice |
| 2026-12-25 | `video_thumbnail` for timeline frames | Faster for the MVP, can be replaced later |
| 2026-12-25 | Login asks only for a name, saved with the onboarding answers in SharedPreferences. Every login shows the onboarding | No server or package needed |
| 2026-12-25 | Onboarding asks three questions, without solo or team | First Cut has no team feature |

## Flutter rules

- Keep logic out of widgets. Widgets show state and send user actions.
- Use sound null safety. Avoid `!` and `dynamic` unless there is a clear reason.
- Prefer `final` fields, `const` constructors and immutable state.
- Use clear, full names. Comment only to explain why.
- Use `Duration` for time, not plain numbers.
- Handle errors where they can happen, and never leave a `catch` block empty.

## Mobile rules

- Dispose every controller, stream subscription and timer.
- After an `await`, check `mounted` before using `BuildContext`.
- Never block the UI thread. Do heavy work in native background code or an isolate.
- Do not load a full video into memory. Pass file paths, and decode frames at the size they are shown.
- Cancel or ignore old work when the user picks another video or leaves the screen.
- Handle these cases: picker cancelled, permission denied, unsupported file, very long video, app sent to background.
- Ask for the fewest permissions possible.
- Keep behaviour the same on iOS and Android. Tell the owner about any difference.
- Check smoothness on a real phone in profile mode, not in debug mode or on a simulator.

## Before saying a task is done

1. `dart format .`
2. `flutter analyze` shows no issues
3. `flutter test` passes, with tests for new logic
4. Tell the owner what changed, what was checked, and what was not checked

## Git

- Commit or push only when the owner asks.
- Keep commits small, with one change in each.
- Never commit API keys, signing files or personal videos.
