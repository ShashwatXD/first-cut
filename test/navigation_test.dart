import 'dart:convert';

import 'package:first_cut/app.dart';
import 'package:first_cut/widgets/widgets.dart';
import 'package:first_cut/features/login/login_screen.dart';
import 'package:first_cut/features/settings/settings_constants.dart';
import 'package:first_cut/features/settings/settings_screen.dart';
import 'package:first_cut/features/welcome/pick_video_tile.dart';
import 'package:first_cut/features/welcome/welcome_constants.dart';
import 'package:first_cut/navigation/app_router.dart';
import 'package:first_cut/navigation/app_routes.dart';
import 'package:first_cut/providers/providers.dart';
import 'package:first_cut/storage/preference_utils.dart';
import 'package:first_cut/storage/secure_storage_utils.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'open_settings.dart';

class _CancelledPicker extends VideoPicker {
  int openCount = 0;

  @override
  Future<String?> pickFromGallery() async {
    openCount++;
    return null;
  }
}

const _user = AppUser(
  name: 'Asha',
  heardFrom: HeardFrom.friend,
  role: UserRole.creator,
  videoKind: VideoKind.vlog,
);

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({
      PreferenceKeys.user: jsonEncode(_user.toJson()),
    });
    await PreferenceUtils.init();
  });

  test('a video path with special characters survives the route', () {
    const videoPath = '/videos/my clip & more?.mp4';
    final route = Uri.parse(AppRoutes.editorFor(videoPath));
    expect(route.path, AppRoutes.editor);
    expect(route.queryParameters[AppRoutes.videoPathParameter], videoPath);
  });

  testWidgets('cancelling the picker stays on the welcome screen', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [videoPickerProvider.overrideWithValue(_CancelledPicker())],
        child: const FirstCutApp(),
      ),
    );
    await tester.tap(find.byTooltip('Pick a video'));
    await tester.pumpAndSettle();

    final tile = tester.widget<PickVideoTile>(find.byType(PickVideoTile));
    expect(tile.isPicking, isFalse);
  });

  testWidgets('the editor without a video goes back to welcome', (
    tester,
  ) async {
    await tester.pumpWidget(const ProviderScope(child: FirstCutApp()));
    final container = ProviderScope.containerOf(
      tester.element(find.byType(FirstCutApp)),
    );
    container.read(appRouterProvider).go(AppRoutes.editor);
    await tester.pumpAndSettle();
    expect(find.byTooltip('Pick a video'), findsOneWidget);
  });

  testWidgets('settings opens from the welcome screen', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: FirstCutApp()));
    await openSettings(tester);
    expect(find.byType(SettingsScreen), findsOneWidget);
  });

  testWidgets('clear data asks first, then empties storage and logs out', (
    tester,
  ) async {
    FlutterSecureStorage.setMockInitialValues({
      SecureStorageKeys.geminiApiKey: 'my-key',
    });
    await PreferenceUtils.set(PreferenceKeys.isFirstCutDone, true);
    await tester.pumpWidget(const ProviderScope(child: FirstCutApp()));
    await openSettings(tester);

    await tester.tap(find.text('Account'));
    await tester.pumpAndSettle();

    Future<void> openDialog() async {
      final button = find.text(SettingsConstants.clearData);
      await tester.ensureVisible(button);
      await tester.tap(button);
      await tester.pumpAndSettle();
    }

    await openDialog();
    await tester.tap(find.text(SettingsConstants.cancel));
    await tester.pumpAndSettle();
    expect(PreferenceUtils.get<String>(PreferenceKeys.user), isNotNull);
    expect(
      await SecureStorageUtils.get(SecureStorageKeys.geminiApiKey),
      'my-key',
    );

    await openDialog();
    await tester.tap(find.text(SettingsConstants.clearData).last);
    await tester.pumpAndSettle();
    expect(PreferenceUtils.get<String>(PreferenceKeys.user), isNull);
    expect(PreferenceUtils.get<bool>(PreferenceKeys.isFirstCutDone), isNull);
    expect(
      await SecureStorageUtils.get(SecureStorageKeys.geminiApiKey),
      isNull,
    );
    expect(find.byType(LoginScreen), findsOneWidget);
  });

  testWidgets('a video can be picked before the entrance ends', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: FirstCutApp()));
    expect(find.byTooltip('Pick a video').hitTestable(), findsOneWidget);
    await tester.pumpAndSettle();
  });

  test('a prompt travels with the video', () {
    final route = Uri.parse(AppRoutes.editorFor('/a.mp4', prompt: 'a & b?'));
    expect(route.queryParameters[AppRoutes.promptParameter], 'a & b?');
  });

  test('every prepared prompt fits the prompt field', () {
    final prompts = [...WelcomeConstants.promptByKind.values];
    for (final prompt in prompts) {
      expect(prompt.length, lessThanOrEqualTo(PromptConstants.maxLength));
    }
  });

  testWidgets('a video kind fills the prompt field', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: FirstCutApp()));
    await tester.pumpAndSettle();
    String? prompt() =>
        tester.widget<TextField>(find.byType(TextField)).controller?.text;

    await tester.tap(find.text('Montage'));
    await tester.pumpAndSettle();
    expect(prompt(), WelcomeConstants.promptByKind[VideoKind.montage]);
    expect(find.text("Let's edit your\nmontage, Asha"), findsOneWidget);
  });

  testWidgets('a prompt without a video asks for one and starts nothing', (
    tester,
  ) async {
    final picker = _CancelledPicker();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [videoPickerProvider.overrideWithValue(picker)],
        child: const FirstCutApp(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Send'));
    expect(picker.openCount, 0);

    await tester.enterText(find.byType(TextField), 'the jump');
    await tester.pump();
    await tester.tap(find.bySemanticsLabel('Send'));
    await tester.pump();
    expect(find.text(FeedbackConstants.videoNeeded), findsOneWidget);
    await tester.pumpAndSettle();
    expect(picker.openCount, 0);
    expect(find.text('the jump'), findsOneWidget);
  });

  testWidgets('welcome fits a small phone with the keyboard open', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 568);
    tester.view.viewInsets = const FakeViewPadding(bottom: 253);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const ProviderScope(child: FirstCutApp()));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
