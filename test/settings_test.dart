import 'package:first_cut/features/settings/settings_screen.dart';
import 'package:first_cut/features/settings/settings_widgets.dart';
import 'package:first_cut/storage/preference_utils.dart';
import 'package:first_cut/storage/secure_storage_utils.dart';
import 'package:first_cut/providers/providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await PreferenceUtils.init();
  });

  testWidgets('saves and removes the key without showing it', (tester) async {
    FlutterSecureStorage.setMockInitialValues({});
    await tester.pumpWidget(
      const ProviderScope(child: MaterialApp(home: SettingsScreen())),
    );
    await tester.pumpAndSettle();
    expect(find.text('Remove key'), findsNothing);

    await tester.enterText(find.byType(TextField), '  my-key  ');
    await tester.tap(find.text('Save key'));
    await tester.pumpAndSettle();
    expect(
      await SecureStorageUtils.get(SecureStorageKeys.geminiApiKey),
      'my-key',
    );
    expect(find.textContaining('my-key'), findsNothing);

    await tester.tap(find.text('Remove key'));
    await tester.pumpAndSettle();
    expect(await SecureStorageUtils.get(SecureStorageKeys.geminiApiKey), null);
  });

  testWidgets('every section opens, also on a small phone', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 568);
    addTearDown(tester.view.reset);
    FlutterSecureStorage.setMockInitialValues({});
    await tester.pumpWidget(
      const ProviderScope(child: MaterialApp(home: SettingsScreen())),
    );
    for (final tab in [
      'Account',
      'Notifications',
      'Usage',
      'Billing',
      'Team',
    ]) {
      final label = find.descendant(
        of: find.byType(TabBar),
        matching: find.text(tab),
      );
      await tester.ensureVisible(label);
      await tester.tap(label);
      await tester.pumpAndSettle();
      expect(find.text(tab), findsNWidgets(2));
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('usage shows the tokens that are left today', (tester) async {
    final container = ProviderContainer.test();
    container.read(tokensUsedTodayProvider.notifier).add(12100);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: SettingsScreen()),
      ),
    );
    await tester.ensureVisible(find.text('Usage'));
    await tester.tap(find.text('Usage'));
    await tester.pumpAndSettle();
    expect(find.text('187,900'), findsOneWidget);
    expect(find.text('left of 200,000'), findsOneWidget);
  });

  testWidgets('a tap anywhere on a row moves its switch', (tester) async {
    await tester.pumpWidget(
      const ProviderScope(child: MaterialApp(home: SettingsScreen())),
    );
    await tester.tap(find.text('Notifications'));
    await tester.pumpAndSettle();
    SettingsSwitchRow row() =>
        tester.widget(find.widgetWithText(SettingsSwitchRow, 'Reminders'));

    expect(row().isOn, isTrue);
    await tester.tap(find.text('Reminders'));
    await tester.pumpAndSettle();
    expect(row().isOn, isFalse);
  });
}
