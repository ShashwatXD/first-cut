import 'dart:async';
import 'dart:convert';

import 'package:first_cut/api/api_client.dart';
import 'package:first_cut/features/welcome/picked_video_tile.dart';
import 'package:first_cut/features/welcome/welcome_screen.dart';
import 'package:first_cut/providers/providers.dart';
import 'package:first_cut/storage/preference_utils.dart';
import 'package:first_cut/widgets/widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _improved = 'Keep the jump, from take-off to landing.';

class _Picker extends VideoPicker {
  @override
  Future<String?> pickFromGallery() async => '/beach.mp4';
}

void main() {
  late Completer<http.Response> answer;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({'gemini_api_key': 'test'});
    await PreferenceUtils.init();
  });

  Future<void> pumpHome(WidgetTester tester) async {
    answer = Completer();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          apiClientProvider.overrideWithValue(
            ApiClient(MockClient((_) => answer.future)),
          ),
          videoPickerProvider.overrideWithValue(_Picker()),
          firstFrameProvider.overrideWith((ref, videoPath) async => null),
        ],
        child: const MaterialApp(home: WelcomeScreen()),
      ),
    );
    await tester.pumpAndSettle();
  }

  void answerWith(String prompt) => answer.complete(
    http.Response(
      jsonEncode({
        'steps': [
          {
            'type': 'function_call',
            'id': 'call-1',
            'name': 'write_request',
            'arguments': {'prompt': prompt},
          },
        ],
      }),
      200,
    ),
  );

  String prompt(WidgetTester tester) =>
      tester.widget<TextField>(find.byType(TextField)).controller!.text;

  Future<void> improve(WidgetTester tester, String text) async {
    await tester.enterText(find.byType(TextField), text);
    await tester.pump();
    await tester.ensureVisible(find.bySemanticsLabel('Improve prompt'));
    await tester.tap(find.bySemanticsLabel('Improve prompt'));
    await tester.pump(const Duration(milliseconds: 50));
  }

  testWidgets('improves the prompt, and undo brings the old one back', (
    tester,
  ) async {
    await pumpHome(tester);
    await improve(tester, 'the jump');
    answerWith(_improved);
    await tester.pumpAndSettle();
    expect(prompt(tester), _improved);

    await tester.tap(find.bySemanticsLabel('Undo'));
    await tester.pumpAndSettle();
    expect(prompt(tester), 'the jump');
    expect(find.bySemanticsLabel('Improve prompt'), findsOneWidget);
  });

  testWidgets('keeps what the user typed while the AI was working', (
    tester,
  ) async {
    await pumpHome(tester);
    await improve(tester, 'the jump');
    await tester.enterText(find.byType(TextField), 'the dog');
    answerWith(_improved);
    await tester.pumpAndSettle();
    expect(prompt(tester), 'the dog');
  });

  testWidgets('without a key it says what is missing', (tester) async {
    FlutterSecureStorage.setMockInitialValues({});
    await pumpHome(tester);
    await improve(tester, 'the jump');
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('Add your Gemini key in Settings first.'), findsOneWidget);
    expect(prompt(tester), 'the jump');
    await tester.pumpAndSettle();
  });

  testWidgets('a picked video waits on the home screen and can be removed', (
    tester,
  ) async {
    await pumpHome(tester);
    SquareIconButton send() => tester.widget(
      find.ancestor(
        of: find.bySemanticsLabel('Send'),
        matching: find.byType(SquareIconButton),
      ),
    );
    expect(send().onTap, isNull);
    await tester.tap(find.byTooltip('Pick a video'));
    await tester.pumpAndSettle();
    expect(find.byType(PickedVideoTile), findsOneWidget);
    expect(send().onTap, isNotNull);

    await tester.tap(find.bySemanticsLabel('Remove video'));
    await tester.pumpAndSettle();
    expect(find.byType(PickedVideoTile), findsNothing);
    expect(send().onTap, isNull);
  });
}
