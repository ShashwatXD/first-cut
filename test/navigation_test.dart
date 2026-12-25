import 'package:first_cut/app.dart';
import 'package:first_cut/features/settings/settings_screen.dart';
import 'package:first_cut/navigation/app_router.dart';
import 'package:first_cut/navigation/app_routes.dart';
import 'package:first_cut/providers/providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _CancelledPicker extends VideoPicker {
  @override
  Future<String?> pickFromGallery() async => null;
}

void main() {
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
    await tester.tap(find.text('Pick a video'));
    await tester.pumpAndSettle();

    final button = tester.widget<FilledButton>(find.byType(FilledButton));
    expect(button.onPressed, isNotNull);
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
    expect(find.text('Pick a video'), findsOneWidget);
  });

  testWidgets('settings opens from the welcome screen', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: FirstCutApp()));
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    expect(find.byType(SettingsScreen), findsOneWidget);
  });

  testWidgets('a video can be picked before the entrance ends', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: FirstCutApp()));
    final button = tester.widget<FilledButton>(find.byType(FilledButton));
    expect(button.onPressed, isNotNull);
    expect(find.text('Pick a video').hitTestable(), findsOneWidget);
    await tester.pumpAndSettle();
  });
}
