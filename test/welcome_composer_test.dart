import 'package:first_cut/design/design.dart';
import 'package:first_cut/features/welcome/pick_video_tile.dart';
import 'package:first_cut/features/welcome/welcome_composer.dart';
import 'package:first_cut/widgets/widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('only the upload box shows a loader while a video is picked', (
    tester,
  ) async {
    final field = TextEditingController(text: 'Keep the jump');
    addTearDown(field.dispose);
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: AppTheme.dark,
          home: Scaffold(
            body: WelcomeComposer(
              field: field,
              breath: 0,
              isPicking: true,
              videoPath: null,
              reference: null,
              onReferenceChanged: (_) {},
              onPick: () {},
              onRemoveVideo: () {},
              onOpenVideo: (_) {},
            ),
          ),
        ),
      ),
    );

    final loader = find.byType(AppLoader);
    expect(loader, findsOneWidget);
    expect(
      find.descendant(of: find.byType(PickVideoTile), matching: loader),
      findsOneWidget,
    );
    final send = tester.widget<SquareIconButton>(
      find.ancestor(
        of: find.byIcon(AppIcons.send),
        matching: find.byType(SquareIconButton),
      ),
    );
    expect(send.onTap, isNull);
  });
}
