import 'package:first_cut/features/settings/settings_screen.dart';
import 'package:first_cut/storage/secure_storage_utils.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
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
}
