import 'package:first_cut/design/design.dart';
import 'package:first_cut/widgets/widgets.dart';
import 'package:first_cut/features/welcome/reference_modal.dart';
import 'package:first_cut/features/welcome/welcome_screen.dart';
import 'package:first_cut/providers/providers.dart';
import 'package:first_cut/storage/preference_utils.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Picker extends VideoPicker {
  @override
  Future<String?> pickFromGallery() async => '/videos/beach day.mp4';
}

Future<void> _openModal(WidgetTester tester) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [videoPickerProvider.overrideWithValue(_Picker())],
      child: const MaterialApp(home: WelcomeScreen()),
    ),
  );
  await tester.pumpAndSettle();
  await tester.ensureVisible(find.text('Add reference'));
  await tester.tap(find.text('Add reference'));
  await tester.pumpAndSettle();
}

Finder _linkField() => find.descendant(
  of: find.byType(ReferenceModal),
  matching: find.byType(TextField),
);

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await PreferenceUtils.init();
  });

  test('knows the links that can be a reference', () {
    ReferenceSource? sourceOf(String link) =>
        VideoReference.fromLink(link)?.source;

    expect(sourceOf('https://youtu.be/abc'), ReferenceSource.youTube);
    expect(sourceOf('www.tiktok.com/@a/video/1'), ReferenceSource.tikTok);
    expect(sourceOf('instagram.com/reel/abc'), ReferenceSource.instagram);
    expect(sourceOf('https://youtube.com'), isNull);
    expect(sourceOf('https://notyoutube.com/abc'), isNull);
    expect(sourceOf('hello there'), isNull);
  });

  testWidgets('a link becomes a chip that can be removed', (tester) async {
    await _openModal(tester);
    await tester.enterText(_linkField(), 'https://example.com/a');
    await tester.pump();
    await tester.tap(find.text('Add to prompt'));
    await tester.pumpAndSettle();
    expect(find.byType(ReferenceModal), findsOneWidget);

    await tester.enterText(_linkField(), 'https://youtu.be/abc');
    await tester.pump();
    await tester.tap(find.text('Add to prompt'));
    await tester.pumpAndSettle();
    expect(find.byType(ReferenceModal), findsNothing);
    expect(find.text('YouTube link'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Remove reference'));
    await tester.pumpAndSettle();
    expect(find.text('Add reference'), findsOneWidget);
  });

  testWidgets('every resolution can be reached on a small phone', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 568);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      const ProviderScope(child: MaterialApp(home: WelcomeScreen())),
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('1080p'));
    await tester.tap(find.text('1080p'));
    await tester.pumpAndSettle();
    for (final resolution in OutputResolution.values) {
      expect(
        find.text(resolution.label).last.hitTestable(),
        findsOneWidget,
        reason: resolution.label,
      );
    }
    await tester.tap(find.text('Cheapest'));
    await tester.pumpAndSettle();
    expect(find.text('360p'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the output resolution is saved', (tester) async {
    await tester.pumpWidget(
      const ProviderScope(child: MaterialApp(home: WelcomeScreen())),
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('1080p'));
    await tester.tap(find.text('1080p'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('720p'));
    await tester.pumpAndSettle();
    expect(find.text('720p'), findsOneWidget);
    expect(
      PreferenceUtils.get<String>(PreferenceKeys.outputResolution),
      '720p',
    );
  });

  testWidgets('a file works on a small phone with the keyboard open', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 568);
    tester.view.viewInsets = const FakeViewPadding(bottom: 253);
    addTearDown(tester.view.reset);
    await _openModal(tester);
    for (final button in ['Choose', 'Add to prompt']) {
      await tester.ensureVisible(find.text(button));
      await tester.pumpAndSettle();
      await tester.tap(find.text(button));
      await tester.pumpAndSettle();
    }
    expect(tester.takeException(), isNull);
    expect(find.text('beach day.mp4'), findsOneWidget);
  });

  testWidgets('a feature that is missing says so at the top, once', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => showComingSoon(context),
            child: const Text('New feature'),
          ),
        ),
      ),
    );
    final button = find.text('New feature');
    await tester.tap(button);
    await tester.pump(AppMotion.standard);
    await tester.tap(button);
    await tester.pump();
    await tester.pump(AppMotion.message ~/ 2);
    expect(find.text(FeedbackConstants.comingSoon), findsOneWidget);
    expect(
      tester.getCenter(find.text(FeedbackConstants.comingSoon)).dy,
      lessThan(100),
    );

    await tester.pumpAndSettle();
    expect(find.text(FeedbackConstants.comingSoon), findsNothing);
  });
}
