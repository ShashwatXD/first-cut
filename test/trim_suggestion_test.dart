import 'dart:async';
import 'dart:convert';

import 'package:first_cut/api/api_client.dart';
import 'package:first_cut/api/api_exception.dart';
import 'package:first_cut/providers/providers.dart';
import 'package:first_cut/storage/preference_utils.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:video_player/video_player.dart';

const _videoPath = '/video.mp4';
const _second = Duration(seconds: 1);

class _FakeEditor extends EditorController {
  _FakeEditor() : super(_videoPath);

  @override
  Future<EditorState> build() async => EditorState(
    video: VideoPlayerController.asset('unused'),
    edit: VideoEdit(timeline: Timeline.full(_second * 10, minLength: _second)),
  );
}

void main() {
  final messenger =
      TestWidgetsFlutterBinding.ensureInitialized().defaultBinaryMessenger;
  const thumbnails = MethodChannel('plugins.justsoft.xyz/video_thumbnail');
  final provider = trimSuggestionProvider(_videoPath);
  final editorProvider = editorControllerProvider(_videoPath);
  late ProviderContainer container;
  late Completer<http.Response> answer;
  late int requestCount;

  int usedToday() => container.read(tokensUsedTodayProvider);
  PromptStatus status() => container.read(provider);
  Timeline timeline() => container.read(editorProvider).requireValue.timeline;

  const explanation = {
    'type': 'function_call',
    'id': 'call-2',
    'name': 'explain_edit',
    'arguments': {
      'reason': 'Both parts show the smile.',
      'suggestions': ['Make it shorter', 'Remove the end', 'One too many'],
    },
  };

  http.Response keepParts({int tokens = 100}) => http.Response(
    jsonEncode({
      'steps': [
        {
          'type': 'function_call',
          'id': 'call-1',
          'name': 'keep_parts',
          'arguments': {
            'parts': [
              {'start_seconds': 2, 'end_seconds': 4},
              {'start_seconds': 6, 'end_seconds': 8},
            ],
          },
        },
        explanation,
      ],
      'usage': {'total_input_tokens': tokens},
    }),
    200,
  );

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await PreferenceUtils.init();
    FlutterSecureStorage.setMockInitialValues({'gemini_api_key': 'test'});
    messenger.setMockMethodCallHandler(
      thumbnails,
      (_) async => Uint8List.fromList([1]),
    );
    answer = Completer();
    requestCount = 0;
    final client = MockClient((_) {
      requestCount++;
      return answer.future;
    });
    container = ProviderContainer.test(
      overrides: [
        editorProvider.overrideWith(_FakeEditor.new),
        apiClientProvider.overrideWithValue(ApiClient(client)),
      ],
    );
    container.listen(provider, (_, _) {});
    container.listen(editorProvider, (_, _) {});
    await container.read(editorProvider.future);
  });

  Future<void> suggest() => container.read(provider.notifier).suggest('smile');

  test('applies every part as one undo step', () async {
    answer.complete(keepParts());
    await suggest();
    expect(status().phase, PromptPhase.done);
    expect(status().totalFrames, 10);
    expect(usedToday(), 100);
    expect(timeline().parts, [
      TimeRange(start: _second * 2, end: _second * 4),
      TimeRange(start: _second * 6, end: _second * 8),
    ]);

    final chat = container.read(chatsProvider).single;
    expect(chat.prompts, ['smile']);
    expect(chat.parts, timeline().parts);

    container.read(editorProvider.notifier).undo();
    expect(timeline().length, _second * 10);
  });

  test('explains the edit and suggests two next steps', () async {
    answer.complete(keepParts());
    await suggest();
    final given = status().answer!;
    expect(given.edit, container.read(editorProvider).requireValue.edit);
    expect(given.reason, 'Both parts show the smile.');
    expect(given.suggestions, ['Make it shorter', 'Remove the end']);
  });

  test('an explanation without an edit is not a match', () async {
    answer.complete(
      http.Response(
        jsonEncode({
          'steps': [explanation],
        }),
        200,
      ),
    );
    await suggest();
    expect((status().error! as ApiException).failure, ApiFailure.noMatch);
    expect(timeline().length, _second * 10);
  });

  test('counts live, then shows the real number', () async {
    final counts = <int>[];
    container.listen(provider, (_, next) => counts.add(next.pendingTokens));
    answer.complete(keepParts());
    await suggest();
    expect(counts, containsAllInOrder([0, 280, 560, 2520, 2801, 0]));
    expect(usedToday(), 100);
  });

  test('a late answer is ignored after cancelling', () async {
    final run = suggest();
    await pumpEventQueue();
    expect(status().phase, PromptPhase.finding);
    container.read(provider.notifier).cancel();
    expect(status().pendingTokens, 0);
    answer.complete(keepParts());
    await run;
    expect(status().phase, PromptPhase.idle);
    expect(timeline().length, _second * 10);
  });

  test('stops asking when the token limit is reached', () async {
    answer.complete(keepParts(tokens: 199000));
    await suggest();
    await suggest();
    expect(requestCount, 1);
    expect(status().phase, PromptPhase.failed);
    expect((status().error! as ApiException).failure, ApiFailure.budgetReached);
  });

  test('the count is saved and starts again on a new day', () async {
    container.read(tokensUsedTodayProvider.notifier).add(500);
    container.invalidate(tokensUsedTodayProvider);
    expect(usedToday(), 500);

    await PreferenceUtils.set(PreferenceKeys.tokensDay, '2020-01-01');
    container.invalidate(tokensUsedTodayProvider);
    expect(usedToday(), 0);
  });

  test('does not send a video that cannot be read', () async {
    messenger.setMockMethodCallHandler(thumbnails, (_) async => null);
    await suggest();
    expect(requestCount, 0);
    expect(status().error, isA<UnreadableFootageException>());
  });
}
