import 'dart:async';

import 'package:first_cut/api/api_exception.dart';
import 'package:first_cut/config/app_config.dart';
import 'package:first_cut/design/design.dart';
import 'package:first_cut/features/editor/edit_panel.dart';
import 'package:first_cut/features/editor/editor_screen.dart';
import 'package:first_cut/features/editor/prompt_error_card.dart';
import 'package:first_cut/features/editor/prompt_progress.dart';
import 'package:first_cut/features/editor/chat_panel.dart';
import 'package:first_cut/features/editor/clip_timeline.dart';
import 'package:first_cut/notifications/work_notifier.dart';
import 'package:first_cut/providers/providers.dart';
import 'package:first_cut/storage/preference_utils.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:video_player/video_player.dart';

const _videoPath = '/video.mp4';
const _addedPath = '/added.mp4';

class _FakeEditor extends EditorController {
  _FakeEditor() : super(_videoPath) {
    players[_addedPath] = VideoPlayerController.asset('unused')
      ..value = const VideoPlayerValue(duration: Duration(seconds: 5));
  }

  @override
  Future<EditorState> build() async => EditorState(
    video: players[_videoPath] = VideoPlayerController.asset('unused'),
    frameRatio: 1,
    edit: VideoEdit(
      timeline: Timeline.full(
        videoPath: '/video.mp4',
        const Duration(seconds: 10),
        minLength: const Duration(seconds: 1),
      ),
    ),
    playhead: playhead,
  );
}

class _FakePicker extends VideoPicker {
  _FakePicker(this.path);

  final String? path;

  @override
  Future<String?> pickFromGallery() async => path;
}

class _FakeSuggestion extends TrimSuggestionController {
  _FakeSuggestion(this.answer) : super(_videoPath);

  final Completer<void> answer;
  TimeRange? selectedPart;

  @override
  Future<void> suggest(String prompt, {TimeRange? selectedPart}) async {
    this.selectedPart = selectedPart;
    state = const PromptStatus(phase: PromptPhase.finding);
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

class _FakeNotifier extends WorkNotifier {
  final List<WorkNotice> notices = [];

  @override
  bool get isSupported => true;

  @override
  Future<void> requestPermission() async {}

  @override
  Future<void> show(WorkNotice notice) async => notices.add(notice);

  @override
  Future<void> clear() async {}

  @override
  Future<void> beginBackgroundTime(Future<void> Function() onTimeUp) async {}

  @override
  Future<void> endBackgroundTime() async {}
}

Future<void> _pumpEditor(
  WidgetTester tester, {
  int? frameCount,
  Completer<void>? answer,
  VideoExporter? exporter,
  WorkNotifier? notifier,
  String prompt = '',
  String? pickedVideo,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        editorControllerProvider(_videoPath).overrideWith(_FakeEditor.new),
        videoPickerProvider.overrideWithValue(_FakePicker(pickedVideo)),
        videoExporterProvider.overrideWithValue(exporter ?? _FakeExporter()),
        if (notifier != null) workNotifierProvider.overrideWithValue(notifier),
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

EditorController _editorOf(WidgetTester tester) => ProviderScope.containerOf(
  tester.element(find.byType(EditorScreen)),
).read(editorControllerProvider(_videoPath).notifier);

List<TimeRange> _partsOf(WidgetTester tester) =>
    // ignore: invalid_use_of_protected_member
    _editorOf(tester).state.requireValue.timeline.parts;

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({'gemini_api_key': 'test'});
    await PreferenceUtils.init();
  });

  const second = Duration(seconds: 1);

  Future<void> splitAt(WidgetTester tester, Duration keptTime) async {
    _editorOf(tester).scrubTo(keptTime);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Split'));
    await tester.pumpAndSettle();
  }

  testWidgets('dragging past the shortest clip shows the limit', (
    tester,
  ) async {
    await _pumpEditor(tester);
    await tester.tap(find.bySemanticsLabel('Clip 1'));
    await tester.pump();
    final timeline = tester.getRect(find.byType(ClipTimeline));
    final edge = Offset(timeline.center.dx - 10, timeline.center.dy);
    Finder limit() => find.byWidgetPredicate(
      (widget) =>
          widget is Container &&
          widget.decoration is BoxDecoration &&
          (widget.decoration! as BoxDecoration).color == AppColors.limit,
    );
    final drag = await tester.startGesture(edge);
    await drag.moveBy(const Offset(30, 0));
    await drag.moveBy(const Offset(AppSizes.secondWidth * 2, 0));
    await tester.pump();
    expect(limit(), findsNothing);
    expect(_partsOf(tester).single.start, greaterThan(second));

    await drag.moveBy(const Offset(AppSizes.secondWidth * 20, 0));
    await tester.pump();
    expect(limit(), findsOneWidget);
    expect(_partsOf(tester).single.start, second * 9);

    await drag.up();
    await tester.pumpAndSettle();
    expect(limit(), findsNothing);
  });

  testWidgets('scrolling the timeline moves the playhead', (tester) async {
    await _pumpEditor(tester);
    final timeline = find.byType(ClipTimeline);
    await tester.timedDrag(
      timeline,
      const Offset(-AppSizes.secondWidth * 3, 0),
      const Duration(seconds: 1),
    );
    await tester.pumpAndSettle();
    expect(find.text('0:02 / 0:10'), findsOneWidget);
  });

  testWidgets('split, then delete the clip that was tapped', (tester) async {
    await _pumpEditor(tester);
    await splitAt(tester, second * 4);
    expect(find.bySemanticsLabel('Clip 2'), findsOneWidget);

    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(_partsOf(tester).length, 2);

    await tester.tapAt(
      tester.getTopLeft(find.bySemanticsLabel('Clip 1')) +
          const Offset(130, 10),
    );
    await tester.pumpAndSettle();
    expect(find.text('Clip 1 · 4.0s'), findsOneWidget);
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(_partsOf(tester).single.start, second * 4);

    await tester.tap(find.bySemanticsLabel('Undo'));
    await tester.pumpAndSettle();
    expect(_partsOf(tester).length, 2);
  });

  testWidgets('holding a clip and dragging it changes the order', (
    tester,
  ) async {
    await _pumpEditor(tester);
    await splitAt(tester, second * 4);
    final timeline = tester.getRect(find.byType(ClipTimeline));
    final drag = await tester.startGesture(
      timeline.center - const Offset(60, 0),
    );
    await tester.pump(const Duration(milliseconds: 600));
    await drag.moveTo(timeline.centerRight - const Offset(5, 0));
    await tester.pumpAndSettle();
    await drag.up();
    await tester.pumpAndSettle();
    expect(_partsOf(tester).map((part) => part.start), [
      second * 4,
      Duration.zero,
    ]);
  });

  testWidgets('a transition and an effect are picked while the video shows', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 568);
    addTearDown(tester.view.reset);
    await _pumpEditor(tester);
    await splitAt(tester, second * 4);
    await tester.ensureVisible(find.text('Transition'));
    await tester.tap(find.text('Transition'));
    await tester.pumpAndSettle();
    expect(find.text('Clip 1 to clip 2'), findsOneWidget);
    expect(find.byType(ClipTimeline), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
    await tester.tap(find.text('Fade'));
    await tester.pumpAndSettle();
    expect(_partsOf(tester)[1].transition, PartTransition.fadeBlack);
    await tester.tap(find.bySemanticsLabel('Done'));
    await tester.pumpAndSettle();
    expect(find.byType(EditPanel), findsNothing);

    _editorOf(tester).scrubTo(second * 6);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Effect'));
    await tester.tap(find.text('Effect'));
    await tester.pumpAndSettle();
    expect(find.text('Clip 2 · 6.0s'), findsOneWidget);
    expect(
      tester.getSize(
        find.descendant(
          of: find.byType(EffectCard).first,
          matching: find.byType(ColorFiltered),
        ),
      ),
      const Size.square(AppSizes.optionCard),
    );
    await tester.tap(find.text('Warm'));
    await tester.pumpAndSettle();
    expect(_partsOf(tester)[1].effect, PartEffect.warm);
    expect(_partsOf(tester)[0].effect, PartEffect.none);
    expect(tester.takeException(), isNull);

    await tester.fling(find.byType(EditPanel), const Offset(0, 80), 800);
    await tester.pumpAndSettle();
    expect(find.byType(EditPanel), findsNothing);
    expect(find.byType(TextField), findsOneWidget);
  });

  testWidgets('back goes one step at a time before it leaves', (tester) async {
    await _pumpEditor(tester);
    final navigator = tester.state<NavigatorState>(find.byType(Navigator));
    Future<void> goBack() async {
      await navigator.maybePop();
      await tester.pump();
      await tester.pump(AppMotion.cut);
    }

    addTearDown(tester.view.reset);
    await tester.showKeyboard(find.byType(TextField));
    tester.view.viewInsets = const FakeViewPadding(bottom: 600);
    await tester.pump();
    await goBack();
    expect(tester.testTextInput.isVisible, isFalse);
    expect(find.byType(EditorScreen), findsOneWidget);
    tester.view.viewInsets = FakeViewPadding.zero;
    await tester.pump();

    await tester.tap(find.text('Effect'));
    await tester.pumpAndSettle();
    await goBack();
    expect(find.byType(EditPanel), findsNothing);

    await tester.enterText(find.byType(TextField), 'the jump');
    await tester.pump();
    await tester.tap(find.bySemanticsLabel('Send'));
    await tester.pump();
    await tester.pump(AppMotion.standard);
    await goBack();
    expect(find.text('the jump'), findsOneWidget);
    expect(find.bySemanticsLabel('Stop'), findsNothing);

    await tester.tap(find.text('Export'));
    await tester.pump();
    await tester.pump(AppMotion.cut);
    await goBack();
    expect(find.text('Split'), findsOneWidget);
    expect(find.byType(EditorScreen), findsOneWidget);
  });

  testWidgets('a tap outside the AI field closes the keyboard', (tester) async {
    await _pumpEditor(tester);
    await tester.showKeyboard(find.byType(TextField));
    await tester.tap(find.byType(ClipTimeline));
    await tester.pumpAndSettle();
    expect(tester.testTextInput.isVisible, isFalse);
  });

  testWidgets('the plus at the end adds a clip, and effects show on clips', (
    tester,
  ) async {
    await _pumpEditor(tester, pickedVideo: _addedPath);
    _editorOf(tester).scrubTo(second * 10);
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Add a clip'));
    await tester.pumpAndSettle();
    expect(find.text('Up to 4:50 more fits in this project.'), findsOneWidget);
    await tester.tap(find.text('Choose a video'));
    await tester.pumpAndSettle();
    expect(_partsOf(tester), hasLength(2));
    expect(_partsOf(tester).last.length, second * 5);

    _editorOf(tester).setEffect(1, PartEffect.warm);
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byType(ClipTimeline),
        matching: find.text('Warm'),
      ),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('undoing the split closes its open panel', (tester) async {
    await _pumpEditor(tester);
    await splitAt(tester, second * 4);
    await tester.tap(find.text('Transition'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Undo'));
    await tester.pumpAndSettle();
    expect(find.byType(EditPanel), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the chat opens over the tools and fits a small phone', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 568);
    addTearDown(tester.view.reset);
    await _pumpEditor(tester);
    expect(find.bySemanticsLabel(RegExp('^Open chat')), findsNothing);
    final container = ProviderScope.containerOf(
      tester.element(find.byType(EditorScreen)),
    );
    final edit = container
        .read(editorControllerProvider(_videoPath))
        .requireValue
        .edit;
    const call = ToolCall(id: '1', name: 'remove_part', arguments: {});
    container.read(chatsProvider.notifier)
      ..addTurn(
        _videoPath,
        const ChatTurn(
          prompt: 'remove the pauses',
          reply: 'Both pauses are gone.',
          calls: [call, call],
          clipCount: 3,
          length: Duration(seconds: 9),
        ),
        edit,
      )
      ..addTurn(
        _videoPath,
        const ChatTurn(prompt: 'what is this?', reply: 'A ball that jumps.'),
        edit,
      );
    await tester.pumpAndSettle();
    expect(find.text('A ball that jumps.'), findsOneWidget);
    expect(find.text('Both pauses are gone.'), findsNothing);

    await tester.tap(find.bySemanticsLabel(RegExp('^Open chat')));
    await tester.pumpAndSettle();
    expect(find.text('remove_part ×2 · 3 clips · 9.0s'), findsOneWidget);
    final bar = find.descendant(
      of: find.byType(AppBar),
      matching: find.byType(Material),
    );
    expect(tester.widget<Material>(bar.first).color, Colors.transparent);
    expect(tester.widget<Material>(bar.first).elevation, 0);
    expect(find.text('what is this?'), findsOneWidget);
    expect(find.text('Split'), findsNothing);
    expect(find.byType(TextField), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.enterText(find.byType(TextField), 'shorter');
    await tester.pump();
    await tester.tap(find.bySemanticsLabel('Send'));
    await tester.pump();
    await tester.pump(AppMotion.standard);
    expect(find.text('shorter'), findsOneWidget);
    expect(find.byType(PromptSteps), findsOneWidget);
    expect(find.text('Finding what you described'), findsOneWidget);

    final navigator = tester.state<NavigatorState>(find.byType(Navigator));
    await navigator.maybePop();
    await tester.pump(AppMotion.cut);
    await navigator.maybePop();
    await tester.pumpAndSettle();
    expect(find.byType(EditorScreen), findsOneWidget);
    expect(find.text('Split'), findsOneWidget);
  });

  testWidgets('the AI hears about the clip that is selected', (tester) async {
    await _pumpEditor(tester);
    await splitAt(tester, second * 4);
    await tester.tapAt(
      tester.getCenter(find.byType(ClipTimeline)) + const Offset(60, 0),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'make it warm');
    await tester.pump();
    await tester.tap(find.bySemanticsLabel('Send'));
    await tester.pump();
    await tester.pump(AppMotion.standard);
    final suggestion =
        ProviderScope.containerOf(
              tester.element(find.byType(EditorScreen)),
            ).read(trimSuggestionProvider(_videoPath).notifier)
            as _FakeSuggestion;
    expect(suggestion.selectedPart?.start, second * 4);
  });

  testWidgets('the selected clip is a chip that can be taken off', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 568);
    addTearDown(tester.view.reset);
    await _pumpEditor(tester);
    await splitAt(tester, second * 4);
    await tester.tapAt(
      tester.getCenter(find.byType(ClipTimeline)) + const Offset(60, 0),
    );
    await tester.pumpAndSettle();
    expect(find.text('Clip 2 · 6.0s'), findsOneWidget);

    tester.view.viewInsets = const FakeViewPadding(bottom: 253);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await tester.tap(find.bySemanticsLabel('Unselect clip'));
    await tester.pumpAndSettle();
    expect(find.text('Clip 2 · 6.0s'), findsNothing);
    expect(find.text('Ask the AI to edit…'), findsOneWidget);
  });

  testWidgets('the editor fits a small phone', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 568);
    addTearDown(tester.view.reset);
    await _pumpEditor(tester);
    await splitAt(tester, second * 4);
    expect(tester.takeException(), isNull);
    expect(find.text('Split').hitTestable(), findsOneWidget);
    expect(find.byType(TextField).hitTestable(), findsOneWidget);
  });

  Future<void> cutVideo(WidgetTester tester) async {
    await tester.tap(find.text('Export'));
    await tester.pump();
    await tester.pump(AppMotion.cut);
    await tester.pump(AppMotion.cut);
  }

  testWidgets('a cut that ends in the background tells the user', (
    tester,
  ) async {
    Future<void> sendLifecycle(AppLifecycleState state) =>
        tester.binding.defaultBinaryMessenger.handlePlatformMessage(
          'flutter/lifecycle',
          const StringCodec().encodeMessage('$state'),
          (_) {},
        );
    final exporter = _FakeExporter();
    final notifier = _FakeNotifier();
    await _pumpEditor(tester, exporter: exporter, notifier: notifier);
    await cutVideo(tester);
    expect(notifier.notices, isEmpty);

    await sendLifecycle(AppLifecycleState.paused);
    exporter.finish();
    await tester.idle();
    expect(notifier.notices, [WorkNotice.processing, WorkNotice.done]);

    await sendLifecycle(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(find.text('Share'), findsOneWidget);
  });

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
    expect(find.text('Export'), findsOneWidget);
  });

  testWidgets('the finished cut fits a small phone', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 568);
    addTearDown(tester.view.reset);
    final exporter = _FakeExporter()..finish();
    await _pumpEditor(tester, exporter: exporter);
    await tester.tap(find.text('Export'));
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
      const PromptStatus(phase: PromptPhase.uploading, uploadProgress: 0.42),
      'Sending your video 42%',
    );
    await expectStep(
      const PromptStatus(phase: PromptPhase.fixing),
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
    expect(find.byType(PromptSteps), findsNothing);
    expect(find.text('the jump'), findsOneWidget);
    expect(find.byType(PromptErrorCard), findsNothing);
  });

  testWidgets('a prompt from the welcome screen is sent by itself', (
    tester,
  ) async {
    await _pumpEditor(tester, prompt: 'the jump');
    await tester.pump(AppMotion.standard);
    expect(find.byType(PromptSteps), findsOneWidget);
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
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.byType(PromptSteps), findsNothing);
  });

  testWidgets('without a key, a waiting prompt stays in the field', (
    tester,
  ) async {
    FlutterSecureStorage.setMockInitialValues({});
    await _pumpEditor(tester, prompt: 'the jump');
    await tester.pumpAndSettle();
    expect(find.text('Add your Gemini key in Settings first.'), findsOneWidget);
    expect(find.byType(PromptSteps), findsNothing);
    expect(find.text('the jump'), findsOneWidget);
  });

  testWidgets('a sent prompt shows its steps in the chat', (tester) async {
    final answer = Completer<void>();
    await _pumpEditor(tester, answer: answer);
    await sendPrompt(tester);
    expect(
      find.descendant(
        of: find.byType(ChatPanel),
        matching: find.byType(PromptSteps),
      ),
      findsOneWidget,
    );
    expect(find.text('the jump'), findsOneWidget);
    // The chat gets the place of the timeline and the tools.
    expect(find.byType(ClipTimeline), findsNothing);
    expect(find.text('Split'), findsNothing);
    expect(find.text('Watching your video…'), findsOneWidget);
    final cut = tester.widget<FilledButton>(find.byType(FilledButton));
    expect(cut.onPressed, isNull);

    answer.complete();
    await tester.pumpAndSettle();
    expect(find.byType(PromptSteps), findsNothing);
    expect(find.text('Watching your video…'), findsNothing);
    expect(find.text('Ask for a change'), findsOneWidget);
  });

  /// Ends the request like the real provider: the turn is in the chat first.
  Future<void> showAnswer(
    WidgetTester tester, {
    required String reason,
    List<ToolCall> calls = const [],
    List<String> suggestions = const [],
  }) async {
    final container = ProviderScope.containerOf(
      tester.element(find.byType(EditorScreen)),
    );
    final edit = container
        .read(editorControllerProvider(_videoPath))
        .requireValue
        .edit;
    container
        .read(chatsProvider.notifier)
        .addTurn(
          _videoPath,
          ChatTurn(prompt: 'the jump', reply: reason, calls: calls),
          edit,
        );
    (container.read(trimSuggestionProvider(_videoPath).notifier)
            as _FakeSuggestion)
        .show(
          PromptStatus(
            phase: PromptPhase.done,
            answer: EditAnswer(
              edit: edit,
              calls: calls,
              explanation: reason,
              reply: reason,
              suggestions: suggestions,
            ),
          ),
        );
    await tester.pumpAndSettle();
  }

  const keepParts = ToolCall(id: '1', name: 'keep_parts', arguments: {});

  testWidgets('a long reply is whole and stays open until it is closed', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 568);
    addTearDown(tester.view.reset);
    final reply = List.filled(60, 'The ball jumps.').join(' ');
    await _pumpEditor(tester);
    await sendPrompt(tester);
    await showAnswer(tester, reason: reply);
    await tester.pump(const Duration(seconds: 30));
    expect(find.text(reply, findRichText: true), findsOneWidget);
    // It opens at its first line.
    final chat = tester.getRect(find.byType(ChatPanel));
    final done = tester.getRect(find.text('Watched your video'));
    expect(chat.contains(done.topLeft), isTrue);
    expect(find.text('the jump'), findsOneWidget);
    expect(find.byType(ClipTimeline), findsNothing);
    expect(tester.takeException(), isNull);

    await tester.tap(find.bySemanticsLabel('Close chat'));
    await tester.pumpAndSettle();
    expect(find.byType(ChatPanel), findsNothing);
    expect(find.byType(ClipTimeline), findsOneWidget);

    await tester.tap(find.bySemanticsLabel(RegExp('^Open chat')));
    await tester.pumpAndSettle();
    expect(find.text(reply, findRichText: true), findsOneWidget);
  });

  testWidgets('a reply can be read next to the keyboard on a big phone', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.reset);
    await _pumpEditor(tester);
    await sendPrompt(tester);
    await showAnswer(tester, reason: 'The ball jumps twice.');
    tester.view.viewInsets = const FakeViewPadding(bottom: 336);
    await tester.pumpAndSettle();
    expect(
      find.text('The ball jumps twice.', findRichText: true),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('an edit says why next to the timeline, and a suggestion is '
      'sent with one tap', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.reset);
    await _pumpEditor(tester);
    await sendPrompt(tester);
    await showAnswer(
      tester,
      reason: 'The jump is in the middle.',
      calls: const [keepParts],
      suggestions: const ['Keep only the landing', 'Make it shorter'],
    );
    final reason = find.text('The jump is in the middle.', findRichText: true);
    expect(find.text('Kept 0:00 to 0:10'), findsOneWidget);
    expect(reason, findsOneWidget);
    expect(find.byType(ClipTimeline), findsOneWidget);
    expect(find.text('Split'), findsOneWidget);

    await tester.tap(find.text('Keep only the landing'));
    await tester.pump();
    await tester.pump(AppMotion.standard);
    expect(find.byType(PromptSteps), findsOneWidget);
    // The older messages stay above the new request.
    expect(reason, findsOneWidget);
    expect(find.text('Make it shorter'), findsNothing);
  });

  testWidgets('a change by hand makes the answer one line', (tester) async {
    await _pumpEditor(tester);
    await sendPrompt(tester);
    await showAnswer(
      tester,
      reason: 'The jump is in the middle.',
      calls: const [keepParts],
    );
    expect(find.byType(ChatPanel), findsOneWidget);

    _editorOf(tester).moveStart(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    expect(find.byType(ChatPanel), findsNothing);
    expect(find.byType(ChatLine), findsOneWidget);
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
    expect(find.text('Split'), findsNothing);
  });
}
