import 'package:first_cut/notifications/notification_constants.dart';
import 'package:first_cut/notifications/work_notifier.dart';
import 'package:first_cut/providers/providers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

const _videoPath = '/video.mp4';

class _FakeNotifier extends WorkNotifier {
  _FakeNotifier({this.isSupported = true});

  @override
  final bool isSupported;

  final List<String> calls = [];
  Future<void> Function()? onTimeUp;

  @override
  Future<void> requestPermission() async => calls.add('ask');

  @override
  Future<void> show(WorkNotice notice) async => calls.add(notice.name);

  @override
  Future<void> clear() async => calls.add('clear');

  @override
  Future<void> beginBackgroundTime(Future<void> Function() onTimeUp) async {
    this.onTimeUp = onTimeUp;
    calls.add('begin');
  }

  @override
  Future<void> endBackgroundTime() async => calls.add('end');
}

class _FakeExport extends ExportController {
  _FakeExport() : super(_videoPath);

  @override
  ExportStatus build() => const ExportIdle();

  void show(ExportStatus status) => state = status;
}

class _FakeSuggestion extends TrimSuggestionController {
  _FakeSuggestion() : super(_videoPath);

  @override
  PromptStatus build() => const PromptStatus();

  void show(PromptPhase phase) => state = PromptStatus(phase: phase);
}

const _video = ExportedVideo(
  path: '/cut.mp4',
  width: 1080,
  height: 1920,
  bytes: 1,
  canSaveToGallery: false,
);

/// The way the phone sends it, so Flutter adds the states in between.
Future<void> _sendLifecycle(AppLifecycleState state) =>
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .handlePlatformMessage(
          'flutter/lifecycle',
          const StringCodec().encodeMessage('$state'),
          (_) {},
        );

void main() {
  late _FakeExport export;
  late _FakeSuggestion suggestion;
  late ProviderContainer container;

  Future<_FakeNotifier> start(
    WidgetTester tester, {
    bool isSupported = true,
  }) async {
    final notifier = _FakeNotifier(isSupported: isSupported);
    export = _FakeExport();
    suggestion = _FakeSuggestion();
    container = ProviderContainer.test(
      overrides: [
        workNotifierProvider.overrideWithValue(notifier),
        exportProvider(_videoPath).overrideWith(() => export),
        trimSuggestionProvider(_videoPath).overrideWith(() => suggestion),
      ],
    );
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const SizedBox.shrink(),
      ),
    );
    container.listen(exportProvider(_videoPath), (_, _) {});
    container.listen(workNotificationProvider(_videoPath), (_, _) {});
    await tester.idle();
    notifier.calls.clear();
    addTearDown(() => _sendLifecycle(AppLifecycleState.resumed));
    return notifier;
  }

  // There are no frames in the background, so these tests never pump after it.
  Future<void> leaveApp() => _sendLifecycle(AppLifecycleState.paused);
  Future<void> openApp() => _sendLifecycle(AppLifecycleState.resumed);

  testWidgets('shows nothing while the app is open', (tester) async {
    final notifier = await start(tester);
    export.show(const ExportRunning(0));
    export.show(const ExportRunning(0.5));
    export.show(const ExportDone(_video));
    await tester.idle();
    expect(notifier.calls, ['ask', 'begin', 'end']);
  });

  testWidgets('says that a cut is being made, then that it is ready', (
    tester,
  ) async {
    final notifier = await start(tester);
    export.show(const ExportRunning(0));
    notifier.calls.clear();

    await leaveApp();
    export.show(const ExportRunning(0.5));
    await tester.idle();
    expect(notifier.calls, ['processing']);

    export.show(const ExportDone(_video));
    await tester.idle();
    expect(notifier.calls, ['processing', 'done', 'end']);

    await openApp();
    await tester.idle();
    expect(notifier.calls.last, 'clear');
  });

  testWidgets('covers an AI edit, and a failure', (tester) async {
    final notifier = await start(tester);
    suggestion.show(PromptPhase.uploading);
    notifier.calls.clear();

    await leaveApp();
    suggestion.show(PromptPhase.finding);
    suggestion.show(PromptPhase.failed);
    await tester.idle();
    expect(notifier.calls, ['processing', 'failed', 'end']);
  });

  testWidgets('a control centre swipe is not the background', (tester) async {
    final notifier = await start(tester);
    export.show(const ExportRunning(0));
    notifier.calls.clear();
    await _sendLifecycle(AppLifecycleState.inactive);
    await tester.idle();
    expect(notifier.calls, isEmpty);
  });

  testWidgets('coming back clears the notice and asks for time again', (
    tester,
  ) async {
    final notifier = await start(tester);
    export.show(const ExportRunning(0));
    await leaveApp();
    await notifier.onTimeUp!();
    expect(notifier.calls.last, 'outOfTime');
    notifier.calls.clear();

    await openApp();
    await tester.idle();
    expect(notifier.calls, ['clear', 'begin']);
  });

  testWidgets('stopping or closing the editor ends the background time', (
    tester,
  ) async {
    final notifier = await start(tester);
    export.show(const ExportRunning(0));
    notifier.calls.clear();
    export.show(const ExportIdle());
    await tester.idle();
    expect(notifier.calls, ['end']);

    export.show(const ExportRunning(0));
    notifier.calls.clear();
    container.dispose();
    await tester.idle();
    expect(notifier.calls, ['clear', 'end']);
  });

  testWidgets('does nothing where it is not supported', (tester) async {
    final notifier = await start(tester, isSupported: false);
    export.show(const ExportRunning(0));
    await leaveApp();
    await tester.idle();
    expect(notifier.calls, isEmpty);
  });

  group('on iPhone', () {
    const plugin = MethodChannel('dexterous.com/flutter/local_notifications');
    const background = MethodChannel(NotificationConstants.backgroundChannel);
    late List<MethodCall> calls;

    void answer(Future<Object?> Function(MethodCall call) handler) {
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      for (final channel in [plugin, background]) {
        messenger.setMockMethodCallHandler(channel, handler);
        addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
      }
    }

    setUp(() {
      TestWidgetsFlutterBinding.ensureInitialized();
      calls = [];
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      IOSFlutterLocalNotificationsPlugin.registerWith();
      answer((call) async {
        calls.add(call);
        return call.method == 'initialize' ? true : null;
      });
    });
    tearDown(() => debugDefaultTargetPlatformOverride = null);

    test('replaces one notice, and only the last one has a sound', () async {
      final notifier = WorkNotifier();
      await notifier.show(WorkNotice.processing);
      await notifier.show(WorkNotice.done);

      expect(calls.map((call) => call.method), ['initialize', 'show', 'show']);
      final shown = [for (final call in calls.skip(1)) call.arguments as Map];
      expect(shown.map((notice) => notice['id']).toSet(), hasLength(1));
      expect(shown.map((notice) => notice['title']), [
        NotificationConstants.processingTitle,
        NotificationConstants.doneTitle,
      ]);
      expect(
        shown.map(
          (notice) => (notice['platformSpecifics'] as Map)['presentSound'],
        ),
        [false, true],
      );
    });

    test('a refused notification does not stop the work', () async {
      answer((call) async => throw PlatformException(code: 'refused'));
      final notifier = WorkNotifier();
      await notifier.show(WorkNotice.done);
      await notifier.beginBackgroundTime(() async {});
      await notifier.endBackgroundTime();
    });
  });
}
