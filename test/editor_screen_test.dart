import 'package:first_cut/config/app_config.dart';
import 'package:first_cut/design/design.dart';
import 'package:first_cut/features/editor/editor_screen.dart';
import 'package:first_cut/features/editor/prompt_sheet.dart';
import 'package:first_cut/features/editor/trim_timeline.dart';
import 'package:first_cut/providers/providers.dart';
import 'package:first_cut/storage/preference_utils.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:video_player/video_player.dart';

const _videoPath = '/video.mp4';

class _FakeEditor extends EditorController {
  _FakeEditor() : super(_videoPath);

  @override
  Future<EditorState> build() async => EditorState(
    video: VideoPlayerController.asset('unused'),
    trim: TrimRange.full(
      const Duration(seconds: 10),
      minLength: const Duration(seconds: 1),
    ),
  );

  @override
  void startDrag() {}

  @override
  Future<void> endDrag() async {}

  @override
  void moveStart(Duration position) =>
      _setTrim(state.requireValue.trim.withStart(position));

  @override
  void moveEnd(Duration position) =>
      _setTrim(state.requireValue.trim.withEnd(position));

  void _setTrim(TrimRange trim) =>
      state = AsyncData(state.requireValue.copyWith(trim: trim));
}

Future<void> _pumpEditor(WidgetTester tester, {int? frameCount}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        editorControllerProvider(_videoPath).overrideWith(_FakeEditor.new),
        timelineFramesProvider.overrideWith(
          (ref, request) => Stream.value(
            List.filled(
              frameCount ?? AppConfig.instance.timelineFrameCount,
              null,
            ),
          ),
        ),
      ],
      child: MaterialApp(
        theme: AppTheme.dark,
        home: const EditorScreen(videoPath: _videoPath),
      ),
    ),
  );
  await tester.pump();
  await tester.pump(AppMotion.standard);
}

Finder _limitLine() => find.byWidgetPredicate(
  (widget) => widget is ColoredBox && widget.color == AppColors.limit,
);

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({'gemini_api_key': 'test'});
    await PreferenceUtils.init();
  });

  testWidgets('dragging past the shortest cut shows the limit', (tester) async {
    await _pumpEditor(tester);
    final timeline = tester.getRect(find.byType(TrimTimeline));
    final drag = await tester.startGesture(timeline.centerLeft);
    await drag.moveBy(const Offset(40, 0));
    await drag.moveBy(const Offset(60, 0));
    await tester.pump();
    expect(_limitLine(), findsNothing);

    await drag.moveBy(Offset(timeline.width, 0));
    await tester.pump();
    expect(_limitLine(), findsOneWidget);
    expect(find.text('9.0s'), findsOneWidget);

    await drag.up();
    await tester.pumpAndSettle();
    expect(_limitLine(), findsNothing);
  });

  testWidgets('cutting plays to the end and shows the result', (tester) async {
    await _pumpEditor(tester);
    await tester.tap(find.text('Cut'));
    await tester.pumpAndSettle();
    expect(find.text('That is your first cut.'), findsOneWidget);
    expect(find.text('Describe the cut'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the cut can be described only when all frames are ready', (
    tester,
  ) async {
    OutlinedButton button() => tester.widget(find.byType(OutlinedButton));
    await _pumpEditor(tester, frameCount: 1);
    expect(button().onPressed, isNull);

    await tester.pumpWidget(const SizedBox());
    await _pumpEditor(tester);
    await tester.tap(find.text('Describe the cut'));
    await tester.pump();
    await tester.pump(AppMotion.standard);
    expect(find.byType(PromptSheet), findsOneWidget);
  });
}
