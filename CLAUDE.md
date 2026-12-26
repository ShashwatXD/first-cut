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
| 2026-12-25 | UI is built from `lib/design` and `lib/widgets`. Screens import `widgets.dart` | Reuse before adding |
| 2026-12-25 | Other constants live in a `*_constants.dart` file beside the code that uses them | Easy to find |
| 2026-12-25 | Riverpod for state, all in `lib/providers`. Screens import only `providers.dart` | One separate layer |
| 2026-12-25 | `appLifecycleProvider` is the only app lifecycle listener | One manager |
| 2026-12-25 | go_router in `lib/navigation`, SharedPreferences for storage | Owner's choice |
| 2026-12-25 | `dev_config.json` is injected at build time and read through `AppConfig` | One place for dev values |
| 2026-12-25 | `lib/api/llm` (Gemini) and `lib/api/backend` stay separate and share only `ApiClient`. A service sends, a repo builds requests and reads answers | Owner's choice |
| 2026-12-25 | The user adds the Gemini key in Settings, saved with `flutter_secure_storage` | The key is never in the code or `dev_config.json` |
| 2026-12-25 | All data types that more than one layer uses live in `lib/models`. They hold no icons, colours or widgets | Owner's choice, easy to find |
| 2026-12-25 | `Timeline.keepParts` in `lib/models` is the one function behind every edit. The UI and the AI tools both use it, and `EditorController.apply` shows the result | One source of truth, one undo history |
| 2026-12-25 | Gemini edits only through the tools in `lib/api/llm/tools`. A tool calls a `Timeline` function and holds no editing rules | A new edit needs one function and one tool |
| 2026-12-26 | Gemini gets the video itself through the Gemini Files API, not frames made by us | Fewer tokens, and it hears the audio |
| 2026-12-25 | `VideoEdit` holds the cut. The UI, the AI tools and undo all work on it | One source of truth |
| 2026-12-25 | Cut makes a real MP4 in the original size, through our own platform channel in `lib/export`. Android uses Media3 Transformer, iOS uses AVFoundation | Owner's choice |
| 2026-12-25 | `share_plus` opens the share sheet. Android also has its own save button, because its share sheet does not always offer to save | Owner's choice |
| 2026-12-25 | The AI has limits: `AI_TOKEN_LIMIT` tokens per day, a length limit for each answer, and a limit on tool calls and parts | One request cannot use up the user's credits |
| 2026-12-25 | The AI can be stopped, and any AI error leaves the edit unchanged | Owner's choice |
| 2026-12-25 | Each video has one chat, saved on the phone with its prompts and its cut. Projects in the side menu shows the newest one | Owner's choice, one is enough for now |
| 2026-12-25 | Login asks only for a name, and every login shows the onboarding | No server needed |
| 2026-12-25 | The home screen has a side menu. A row without a feature says "Coming soon" | Owner's choice, features come later |
| 2026-12-26 | The editor is a full editing screen: preview, clip timeline, tools, and the AI field below. New project in the side menu opens it without a prompt | Owner's choice |
| 2026-12-26 | Clips play in the order of `Timeline.parts` and never overlap. Each `TimeRange` holds its own effect and the transition before it | Owner's choice, the AI and the hand edits share one model |
| 2026-12-26 | Colour numbers for effects live only in `PartEffect`. The preview and both exporters use them | The video looks like the preview |
| 2026-12-26 | A project can have several videos. They share one line of time in `Timeline.videos`, a new one goes to the end, and a clip never crosses from one video into another. The first video sets the size | Owner asked for it, and `keepParts` stays the one edit function |
| 2026-12-26 | Gemini gets the last messages and tool calls as text, with a limit in `EditRequestConstants`. The chat is saved with the project and opens as a panel in the editor | It understands "a bit shorter", and works after a restart |
| 2026-12-26 | `aiTools` in `lib/api/llm/tools/ai_tools.dart` is the one list of everything Gemini can call. All tools have one shape, and `ToolHandler` runs them | Owner's choice, one source of truth |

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
