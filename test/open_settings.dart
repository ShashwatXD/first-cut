import 'package:first_cut/features/drawer/account_menu.dart';
import 'package:first_cut/features/drawer/drawer_constants.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> openAccountMenu(WidgetTester tester) async {
  await tester.tap(find.byType(DrawerButton));
  await tester.pumpAndSettle();
  await tester.ensureVisible(find.byType(AccountTile));
  await tester.tap(find.byType(AccountTile));
  await tester.pumpAndSettle();
}

Future<void> openSettings(WidgetTester tester) async {
  await openAccountMenu(tester);
  await tester.tap(find.text(DrawerConstants.settings));
  await tester.pumpAndSettle();
}
