import 'dart:async';

import 'package:first_cut/api/api_exception.dart';
import 'package:first_cut/config/app_config.dart';
import 'package:first_cut/design/design.dart';
import 'package:first_cut/features/editor/editor_screen.dart';
import 'package:first_cut/features/editor/prompt_progress.dart';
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
    timeline: Timeline.full(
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
      _setTrim(state.requireValue.timeline.withStart(position));

  @override
  void moveEnd(Duration position) =>
      _setTrim(state.requireValue.timeline.withEnd(position));

  void _setTrim(Timeline trim) =>
      state = AsyncData(state.requireValue.copyWith(timeline: trim));
}

class _FakeSuggestion extends TrimSuggestionController {
  _FakeSuggestion(this.answer) : super(_videoPath);

  final Completer<void> answer;

  @override
  Future<void> suggest(String request) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() => answer.future);
  }
}

Future<void> _pumpEditor(
  WidgetTester tester, {
  int? frameCount,
  Completer<void>? answer,
  String prompt = '',
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        editorControllerProvider(_videoPath).overrideWith(_FakeEditor.new),
        trimSuggestionProvider(
          _videoPath,
        ).overrideWith(() => _FakeSuggestion(answer ?? Completer())),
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
        home: EditorScreen(videoPath: _videoPath, prompt: prompt),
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
    expect(find.byType(TextField), findsNothing);
    expect(tester.takeException(), isNull);
  });

  Future<void> sendPrompt(WidgetTester tester) async {
    await tester.enterText(find.byType(TextField), 'the jump');
    await tester.pump();
    await tester.tap(find.bySemanticsLabel('Send'));
    await tester.pump();
    await tester.pump(AppMotion.standard);
  }

  testWidgets('a prompt is not sent until all frames are read', (tester) async {
    await _pumpEditor(tester, frameCount: 1);
    await sendPrompt(tester);
    expect(find.byType(PromptBubble), findsOneWidget);
    expect(find.text('Reading frame 2 of 10'), findsOneWidget);
    expect(find.text('Finding the part you described'), findsNothing);
  });

  testWidgets('a prompt from the welcome screen is sent by itself', (
    tester,
  ) async {
    await _pumpEditor(tester, prompt: 'the jump');
    await tester.pump(AppMotion.standard);
    expect(find.byType(PromptBubble), findsOneWidget);
    expect(find.text('Finding the part you described'), findsOneWidget);
  });

  testWidgets('a prompt works with less motion', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final answer = Completer<void>();
    await _pumpEditor(tester, answer: answer);
    await sendPrompt(tester);
    answer.complete();
    await tester.pump();
    await tester.pump();
    await tester.pump(AppMotion.resultHold);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.byType(PromptBubble), findsNothing);
  });

  testWidgets('without a key, a waiting prompt stays in the field', (
    tester,
  ) async {
    FlutterSecureStorage.setMockInitialValues({});
    await _pumpEditor(tester, prompt: 'the jump');
    await tester.pumpAndSettle();
    expect(find.text('Add your Gemini key in Settings first.'), findsOneWidget);
    expect(find.byType(PromptBubble), findsNothing);
    expect(find.text('the jump'), findsOneWidget);
  });

  testWidgets('a sent prompt shows its steps, then leaves', (tester) async {
    final answer = Completer<void>();
    await _pumpEditor(tester, answer: answer);
    await sendPrompt(tester);
    expect(find.byType(PromptBubble), findsOneWidget);
    expect(find.text('Kept 0.0s to 10.0s'), findsNothing);
    final cut = tester.widget<FilledButton>(find.byType(FilledButton));
    expect(cut.onPressed, isNull);

    answer.complete();
    await tester.pump();
    await tester.pump();
    expect(find.text('Kept 0.0s to 10.0s'), findsOneWidget);

    await tester.pump(AppMotion.resultHold);
    await tester.pumpAndSettle();
    expect(find.byType(PromptBubble), findsNothing);
    expect(find.text('Ask for a change'), findsOneWidget);
  });

  testWidgets('a failed prompt comes back to the field', (tester) async {
    final answer = Completer<void>();
    await _pumpEditor(tester, answer: answer);
    await sendPrompt(tester);
    answer.completeError(const ApiException(ApiFailure.offline));
    await tester.pumpAndSettle();
    expect(find.text('You are offline. Check your internet.'), findsOneWidget);
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller?.text,
      'the jump',
    );
  });

  testWidgets('fits a small phone with the keyboard open', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 568);
    tester.view.viewInsets = const FakeViewPadding(bottom: 253);
    addTearDown(tester.view.reset);
    await _pumpEditor(tester);
    await sendPrompt(tester);
    expect(tester.takeException(), isNull);
    expect(find.text('Cut'), findsNothing);
  });
}
