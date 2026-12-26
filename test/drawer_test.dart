import 'dart:convert';

import 'package:first_cut/app.dart';
import 'package:first_cut/design/design.dart';
import 'package:first_cut/features/drawer/account_menu.dart';
import 'package:first_cut/features/drawer/app_drawer.dart';
import 'package:first_cut/features/drawer/drawer_constants.dart';
import 'package:first_cut/features/editor/editor_screen.dart';
import 'package:first_cut/features/login/login_screen.dart';
import 'package:first_cut/features/settings/settings_screen.dart';
import 'package:first_cut/providers/providers.dart';
import 'package:first_cut/storage/preference_utils.dart';
import 'package:first_cut/widgets/widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'open_settings.dart';

class _FakePicker extends VideoPicker {
  @override
  Future<String?> pickFromGallery() async => '/picked.mp4';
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

  Future<void> openWithButton(WidgetTester tester) async {
    await tester.pumpWidget(const ProviderScope(child: FirstCutApp()));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(DrawerButton));
    await tester.pumpAndSettle();
    expect(find.byType(AppDrawer), findsOneWidget);
  }

  testWidgets('a swipe from the left edge opens it', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: FirstCutApp()));
    await tester.pumpAndSettle();
    expect(find.byType(AppDrawer), findsNothing);

    await tester.dragFrom(const Offset(30, 300), const Offset(300, 0));
    await tester.pumpAndSettle();
    expect(find.byType(AppDrawer), findsOneWidget);
  });

  testWidgets('the keyboard stays closed after typing a prompt', (
    tester,
  ) async {
    await tester.pumpWidget(const ProviderScope(child: FirstCutApp()));
    await tester.pumpAndSettle();
    final openDrawer = {
      'button': () => tester.tap(find.byType(DrawerButton)),
      'swipe': () =>
          tester.dragFrom(const Offset(30, 300), const Offset(300, 0)),
    };
    for (final MapEntry(key: way, value: open) in openDrawer.entries) {
      await tester.showKeyboard(find.byType(TextField));
      expect(tester.testTextInput.isVisible, isTrue);
      await open();
      await tester.pumpAndSettle();
      expect(find.byType(AppDrawer), findsOneWidget);
      expect(tester.testTextInput.isVisible, isFalse, reason: way);

      await tester.tap(find.byTooltip(DrawerConstants.close));
      await tester.pumpAndSettle();
      expect(tester.testTextInput.isVisible, isFalse, reason: 'close, $way');
    }
  });

  testWidgets('home and the close button close it', (tester) async {
    await openWithButton(tester);
    await tester.tap(find.text(DrawerConstants.home.label));
    await tester.pumpAndSettle();
    expect(find.byType(AppDrawer), findsNothing);

    await tester.tap(find.byType(DrawerButton));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip(DrawerConstants.close));
    await tester.pumpAndSettle();
    expect(find.byType(AppDrawer), findsNothing);
  });

  testWidgets('a row without a feature says so', (tester) async {
    await openWithButton(tester);
    await tester.tap(find.text(DrawerConstants.skills.label));
    await tester.pump();
    expect(find.text(FeedbackConstants.comingSoon), findsOneWidget);
    await tester.pumpAndSettle();
  });

  testWidgets('a new project opens the editor without the typed prompt', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [videoPickerProvider.overrideWithValue(_FakePicker())],
        child: const FirstCutApp(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'keep the jump');
    await tester.tap(find.byType(DrawerButton));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Projects'));
    await tester.pumpAndSettle();
    expect(find.text('New project'), findsNothing);
    await tester.tap(find.text('Projects'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('New project'));
    await tester.pump();
    await tester.pump(AppMotion.cut);
    final editor = tester.widget<EditorScreen>(find.byType(EditorScreen));
    expect(editor.videoPath, '/picked.mp4');
    expect(editor.prompt, isEmpty);
  });

  testWidgets('projects shows the newest chat and opens its video', (
    tester,
  ) async {
    const second = Duration(seconds: 1);
    final edit = VideoEdit(
      timeline: Timeline.full(
        videoPath: '/video.mp4',
        second * 10,
        minLength: second,
      ),
    );
    await openWithButton(tester);
    expect(find.text(DrawerConstants.noChats), findsOneWidget);

    ProviderScope.containerOf(
        tester.element(find.byType(AppDrawer)),
      ).read(chatsProvider.notifier)
      ..addTurn('/old.mp4', const ChatTurn(prompt: 'keep the jump'), edit)
      ..addTurn('/new.mp4', const ChatTurn(prompt: 'keep the smile'), edit);
    await tester.pumpAndSettle();
    expect(find.text('keep the jump'), findsNothing);

    await tester.tap(find.text('keep the smile'));
    await tester.pump();
    await tester.pump(AppMotion.cut);
    expect(
      tester.widget<EditorScreen>(find.byType(EditorScreen)).videoPath,
      '/new.mp4',
    );
  });

  testWidgets('settings open from the menu on the name', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: FirstCutApp()));
    await tester.pumpAndSettle();
    expect(find.byTooltip(DrawerConstants.settings), findsNothing);

    await openSettings(tester);
    expect(find.byType(SettingsScreen), findsOneWidget);
    expect(find.byType(AppDrawer, skipOffstage: false), findsNothing);
  });

  testWidgets('the menu stands over the name, and logs out', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: FirstCutApp()));
    await tester.pumpAndSettle();
    await openAccountMenu(tester);
    final logOut = find.text(DrawerConstants.logOut);
    expect(
      tester.getBottomLeft(logOut).dy,
      lessThan(tester.getTopLeft(find.byType(AccountTile)).dy),
    );

    await tester.tapAt(const Offset(700, 50));
    await tester.pumpAndSettle();
    expect(logOut, findsNothing);
    expect(find.byType(AppDrawer), findsOneWidget);

    await tester.tap(find.byType(AccountTile));
    await tester.pumpAndSettle();
    await tester.tap(logOut);
    await tester.pumpAndSettle();
    expect(find.byType(LoginScreen), findsOneWidget);
  });

  testWidgets('it scrolls on a small phone', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 480);
    addTearDown(tester.view.reset);
    await openWithButton(tester);
    expect(tester.takeException(), isNull);
    await tester.ensureVisible(find.text(_user.name));
    await tester.pumpAndSettle();
    expect(find.text(_user.name).hitTestable(), findsOneWidget);
  });
}
