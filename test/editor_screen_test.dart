import 'dart:async';

import 'package:first_cut/api/api_exception.dart';
import 'package:first_cut/config/app_config.dart';
import 'package:first_cut/design/design.dart';
import 'package:first_cut/features/editor/editor_screen.dart';
import 'package:first_cut/features/editor/prompt_error_card.dart';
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
    edit: VideoEdit(
      timeline: Timeline.full(
        const Duration(seconds: 10),
        minLength: const Duration(seconds: 1),
      ),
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

  void _setTrim(Timeline trim) {
    final current = state.requireValue;
    state = AsyncData(
      current.copyWith(edit: current.edit.copyWith(timeline: trim)),
    );
  }
}

class _FakeSuggestion extends TrimSuggestionController {
  _FakeSuggestion(this.answer) : super(_videoPath);

  final Completer<void> answer;

  @override
  Future<void> suggest(String prompt) async {
    state = const PromptStatus(phase: PromptPhase.finding, totalFrames: 12);
    try {
      await answer.future;
      state = state.copyWith(phase: PromptPhase.done);
    } on Object catch (error) {
      state = state.copyWith(phase: PromptPhase.failed, error: error);
    }
  }

  void show(PromptStatus status) => state = status;
}

class _FakeExporter extends VideoExporter {
  final Completer<ExportedVideo> answer = Completer();
  int cancelCount = 0;
  int saveCount = 0;
  int shareCount = 0;

  void finish() => answer.complete(
    const ExportedVideo(
      path: '/cut.mp4',
      width: 1080,
      height: 1920,
      bytes: 18000000,
      canSaveToGallery: true,
    ),
  );

  @override
  Future<ExportedVideo> export(
    String videoPath,
    Timeline timeline, {
    required void Function(double progress) onProgress,
  }) {
    onProgress(0.42);
    return answer.future;
  }

  @override
  Future<void> cancel() async => cancelCount++;

  @override
  Future<void> saveToGallery(ExportedVideo video) async => saveCount++;

  @override
  Future<void> share(ExportedVideo video, {Rect? origin}) async => shareCount++;
}

Future<void> _pumpEditor(
  WidgetTester tester, {
  int? frameCount,
  Completer<void>? answer,
  VideoExporter? exporter,
  String prompt = '',
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        editorControllerProvider(_videoPath).overrideWith(_FakeEditor.new),
        videoExporterProvider.overrideWithValue(exporter ?? _FakeExporter()),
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

  Future<void> cutVideo(WidgetTester tester) async {
    await tester.tap(find.text('Cut'));
    await tester.pump();
    await tester.pump(AppMotion.cut);
    await tester.pump(AppMotion.cut);
  }

  testWidgets('cutting makes a video that can be saved and shared', (
    tester,
  ) async {
    final exporter = _FakeExporter();
    await _pumpEditor(tester, exporter: exporter);
    await cutVideo(tester);
    expect(find.text('That is your first cut.'), findsOneWidget);
    expect(find.text('Making your video 42%'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);

    exporter.finish();
    await tester.pumpAndSettle();
    expect(find.text('10.0s · 1080 × 1920 · 18.0 MB'), findsOneWidget);
    await tester.tap(find.text('Save to phone'));
    await tester.tap(find.text('Share'));
    await tester.pumpAndSettle();
    expect(exporter.saveCount, 1);
    expect(exporter.shareCount, 1);
  });

  testWidgets('stopping the export goes back to the edit', (tester) async {
    final exporter = _FakeExporter();
    await _pumpEditor(tester, exporter: exporter);
    await cutVideo(tester);
    await tester.tap(find.text('Stop'));
    await tester.pumpAndSettle();
    expect(exporter.cancelCount, 1);
    expect(find.text('Cut'), findsOneWidget);
  });

  testWidgets('the finished cut fits a small phone', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 568);
    addTearDown(tester.view.reset);
    final exporter = _FakeExporter()..finish();
    await _pumpEditor(tester, exporter: exporter);
    await tester.tap(find.text('Cut'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Share').hitTestable(), findsOneWidget);
    expect(find.text('Pick another video').hitTestable(), findsOneWidget);
  });

  Future<void> sendPrompt(WidgetTester tester) async {
    await tester.enterText(find.byType(TextField), 'the jump');
    await tester.pump();
    await tester.tap(find.bySemanticsLabel('Send'));
    await tester.pump();
    await tester.pump(AppMotion.standard);
  }

  testWidgets('shows what the AI is doing', (tester) async {
    await _pumpEditor(tester);
    await sendPrompt(tester);
    final suggestion =
        ProviderScope.containerOf(
              tester.element(find.byType(EditorScreen)),
            ).read(trimSuggestionProvider(_videoPath).notifier)
            as _FakeSuggestion;
    Future<void> expectStep(PromptStatus status, String detail) async {
      suggestion.show(status);
      await tester.pump();
      await tester.pump(AppMotion.standard);
      expect(find.text(detail), findsOneWidget);
    }

    await expectStep(
      const PromptStatus(
        phase: PromptPhase.reading,
        readFrames: 1,
        totalFrames: 12,
      ),
      'Reading frame 2 of 12',
    );
    await expectStep(
      const PromptStatus(phase: PromptPhase.fixing, totalFrames: 12),
      'That cut did not fit, trying again',
    );
  });

  testWidgets('offers a retry only when it can help', (tester) async {
    final answer = Completer<void>();
    await _pumpEditor(tester, answer: answer);
    await sendPrompt(tester);
    answer.completeError(const ApiException(ApiFailure.budgetReached));
    await tester.pumpAndSettle();
    expect(find.byType(PromptErrorCard), findsOneWidget);
    expect(find.text('Try again'), findsNothing);
  });

  testWidgets('stop brings the prompt back', (tester) async {
    await _pumpEditor(tester);
    await sendPrompt(tester);
    await tester.tap(find.bySemanticsLabel('Stop'));
    await tester.pumpAndSettle();
    expect(find.byType(PromptBubble), findsNothing);
    expect(find.text('the jump'), findsOneWidget);
    expect(find.byType(PromptErrorCard), findsNothing);
  });

  testWidgets('a prompt from the welcome screen is sent by itself', (
    tester,
  ) async {
    await _pumpEditor(tester, prompt: 'the jump');
    await tester.pump(AppMotion.standard);
    expect(find.byType(PromptBubble), findsOneWidget);
    expect(find.text('Finding what you described'), findsOneWidget);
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
    expect(find.textContaining('Kept 0:00 to 0:10'), findsNothing);
    final cut = tester.widget<FilledButton>(find.byType(FilledButton));
    expect(cut.onPressed, isNull);

    answer.complete();
    await tester.pump();
    await tester.pump();
    expect(find.textContaining('Kept 0:00 to 0:10'), findsOneWidget);

    await tester.pump(AppMotion.resultHold);
    await tester.pumpAndSettle();
    expect(find.byType(PromptBubble), findsNothing);
    expect(find.text('Ask for a change'), findsOneWidget);
  });

  testWidgets('the answer says why, and a suggestion is sent with one tap', (
    tester,
  ) async {
    await _pumpEditor(tester);
    final container = ProviderScope.containerOf(
      tester.element(find.byType(EditorScreen)),
    );
    final suggestion =
        container.read(trimSuggestionProvider(_videoPath).notifier)
            as _FakeSuggestion;
    suggestion.show(
      PromptStatus(
        phase: PromptPhase.done,
        answer: EditAnswer(
          edit: container
              .read(editorControllerProvider(_videoPath))
              .requireValue
              .edit,
          reason: 'The jump is in the middle.',
          suggestions: const ['Keep only the landing', 'Make it shorter'],
        ),
      ),
    );
    await tester.pump();
    await tester.pump(AppMotion.resultHold);
    await tester.pumpAndSettle();
    expect(find.text('Kept 0:00 to 0:10'), findsOneWidget);
    expect(find.text('The jump is in the middle.'), findsOneWidget);

    await tester.tap(find.text('Keep only the landing'));
    await tester.pump();
    await tester.pump(AppMotion.standard);
    expect(find.byType(PromptBubble), findsOneWidget);
    expect(find.text('The jump is in the middle.'), findsNothing);
  });

  testWidgets('a change by hand hides the old answer', (tester) async {
    await _pumpEditor(tester);
    final container = ProviderScope.containerOf(
      tester.element(find.byType(EditorScreen)),
    );
    final editor = editorControllerProvider(_videoPath);
    (container.read(trimSuggestionProvider(_videoPath).notifier)
            as _FakeSuggestion)
        .show(
          PromptStatus(
            phase: PromptPhase.done,
            answer: EditAnswer(
              edit: container.read(editor).requireValue.edit,
              reason: 'The jump is in the middle.',
            ),
          ),
        );
    await tester.pump();
    await tester.pump(AppMotion.resultHold);
    await tester.pumpAndSettle();
    expect(find.text('The jump is in the middle.'), findsOneWidget);

    container.read(editor.notifier).moveStart(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    expect(find.text('The jump is in the middle.'), findsNothing);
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

    final container = ProviderScope.containerOf(
      tester.element(find.byType(EditorScreen)),
    );
    final phases = <PromptPhase>[];
    container.listen(
      trimSuggestionProvider(_videoPath),
      (_, next) => phases.add(next.phase),
    );
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(phases, [PromptPhase.finding, PromptPhase.failed]);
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
