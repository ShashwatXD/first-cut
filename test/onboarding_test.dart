import 'package:first_cut/features/onboarding/question_view.dart';
import 'package:first_cut/app.dart';
import 'package:first_cut/design/design.dart';
import 'package:first_cut/providers/providers.dart';
import 'package:first_cut/storage/preference_utils.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'open_settings.dart';

Future<void> _openApp(WidgetTester tester) async {
  await tester.pumpWidget(
    ProviderScope(key: UniqueKey(), child: const FirstCutApp()),
  );
  await tester.pumpAndSettle();
}

Future<void> _logIn(WidgetTester tester) async {
  await tester.enterText(find.byType(TextField), '  Asha ');
  await tester.pump();
  await tester.tap(find.text('Continue'));
  await tester.pumpAndSettle();
}

Future<void> _tap(WidgetTester tester, String text) async {
  final target = find.text(text).first;
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
  await tester.tap(target);
  await tester.pumpAndSettle();
}

Future<void> _pass(WidgetTester tester, Duration hold) async {
  await tester.pump(hold);
  await tester.pumpAndSettle();
}

Future<void> _answerAll(WidgetTester tester) async {
  await _pass(tester, AppMotion.greetingHold);
  await _tap(tester, 'AI tools');
  await _tap(tester, 'Claude');
  await _pass(tester, AppMotion.answerHold);
  await _tap(tester, 'Student');
  await _pass(tester, AppMotion.answerHold);
  await _tap(tester, 'Vlog');
  await _tap(tester, 'Get started');
}

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    await PreferenceUtils.init();
  });

  test('a user survives saving, and unknown answers become null', () {
    const user = AppUser(
      name: 'Asha',
      heardFrom: HeardFrom.claude,
      role: UserRole.student,
      videoKind: VideoKind.vlog,
    );
    final json = user.toJson();
    expect(AppUser.fromJson(json).toJson(), json);
    expect(AppUser.fromJson({...json, 'role': 'pilot'}).isOnboarded, isFalse);
  });

  testWidgets('the answers are saved and change the home screen', (
    tester,
  ) async {
    await _openApp(tester);
    await _logIn(tester);
    expect(find.text('Welcome, Asha!'), findsOneWidget);
    expect(find.text('How did you\nhear about us?'), findsNothing);

    await _answerAll(tester);
    expect(find.text("Let's edit your\nvlog, Asha"), findsOneWidget);

    await _openApp(tester);
    expect(find.byTooltip('Pick a video'), findsOneWidget);
    final user = ProviderScope.containerOf(
      tester.element(find.byType(FirstCutApp)),
    ).read(userProvider);
    expect(user?.heardFrom, HeardFrom.claude);
    expect(user?.role, UserRole.student);
  });

  testWidgets('every login shows the onboarding again', (tester) async {
    await _openApp(tester);
    await _logIn(tester);
    await _answerAll(tester);

    await openSettings(tester);
    await _tap(tester, 'Account');
    await _tap(tester, 'Log out');
    expect(find.text('What should\nwe call you?'), findsOneWidget);

    await _logIn(tester);
    expect(find.text('Welcome, Asha!'), findsOneWidget);
    await _pass(tester, AppMotion.greetingHold);
    expect(find.text('How did you\nhear about us?'), findsOneWidget);
  });

  testWidgets('back returns to the question before', (tester) async {
    await _openApp(tester);
    await _logIn(tester);
    await _pass(tester, AppMotion.greetingHold);
    expect(find.byType(BackButton), findsNothing);
    await _tap(tester, 'Friend');
    await _pass(tester, AppMotion.answerHold);
    expect(find.text('What best\ndescribes you?'), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('How did you\nhear about us?'), findsOneWidget);
    final line = tester.widget<AnswerLine>(find.byType(AnswerLine));
    expect(line.isRunning, isFalse);

    await _tap(tester, 'Friend');
    await _pass(tester, AppMotion.answerHold);
    expect(find.text('What best\ndescribes you?'), findsOneWidget);
  });

  testWidgets('login needs a name', (tester) async {
    await _openApp(tester);
    await tester.enterText(find.byType(TextField), '   ');
    await tester.pump();
    final button = tester.widget<FilledButton>(find.byType(FilledButton));
    expect(button.onPressed, isNull);
  });

  testWidgets('everything fits a small phone with less motion', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 568);
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await _openApp(tester);
    await _logIn(tester);
    await _answerAll(tester);
    expect(tester.takeException(), isNull);
    expect(find.byTooltip('Pick a video'), findsOneWidget);
  });
}
