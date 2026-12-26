import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:first_cut/api/api_client.dart';
import 'package:first_cut/api/api_exception.dart';
import 'package:first_cut/providers/providers.dart';
import 'package:first_cut/storage/preference_utils.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:video_player/video_player.dart';

final _folder = Directory.systemTemp.createTempSync('first_cut_test');
final _videoPath = '${_folder.path}/video.MOV';
const _second = Duration(seconds: 1);

class _FakeEditor extends EditorController {
  _FakeEditor() : super(_videoPath);

  @override
  Future<EditorState> build() async => EditorState(
    video: players[_videoPath] = VideoPlayerController.asset('unused'),
    frameRatio: 1,
    edit: VideoEdit(
      timeline: Timeline.full(
        videoPath: _videoPath,
        _second * 10,
        minLength: _second,
      ),
    ),
    playhead: playhead,
  );
}

Future<void> _until(bool Function() isTrue) async {
  while (!isTrue()) {
    await Future<void>.delayed(const Duration(milliseconds: 1));
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  tearDownAll(() => _folder.deleteSync(recursive: true));
  final provider = trimSuggestionProvider(_videoPath);
  final editorProvider = editorControllerProvider(_videoPath);
  late ProviderContainer container;
  late Completer<http.Response> answer;
  late int requestCount;
  late List<http.Request> uploads;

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
    File(_videoPath).writeAsBytesSync([1, 2, 3]);
    uploads = [];
    answer = Completer();
    requestCount = 0;
    final client = MockClient((request) async {
      if (!request.url.path.endsWith('/interactions')) {
        uploads.add(request);
        return http.Response(
          jsonEncode({
            'file': {
              'name': 'files/abc',
              'uri': 'https://example.com/files/abc',
              'state': 'ACTIVE',
            },
          }),
          200,
          headers: {'x-goog-upload-url': 'https://example.com/upload'},
        );
      }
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
    expect(status().uploadProgress, 1);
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

  test('uploads the video itself, and only once', () async {
    answer.complete(keepParts());
    await suggest();
    await suggest();
    expect(requestCount, 2);
    expect(uploads, hasLength(2));
    final [start, bytes] = uploads;
    expect(start.headers['X-Goog-Upload-Header-Content-Type'], 'video/mov');
    expect(start.body, isNot(contains('MOV')));
    expect(bytes.bodyBytes, [1, 2, 3]);
    expect(bytes.headers.keys, isNot(contains('x-goog-api-key')));
  });

  test('uploads again after Gemini lost the video', () async {
    answer.complete(http.Response('', 503));
    await suggest();
    expect(status().phase, PromptPhase.failed);
    await suggest();
    expect(uploads, hasLength(4));
  });

  test('does not upload a video over the limit', () async {
    container.read(tokensUsedTodayProvider.notifier).add(199500);
    await suggest();
    expect(uploads, isEmpty);
    expect((status().error! as ApiException).failure, ApiFailure.budgetReached);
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

  test('shows an estimate, then counts the real number', () async {
    final counts = <int>[];
    container.listen(provider, (_, next) => counts.add(next.pendingTokens));
    answer.complete(keepParts());
    await suggest();
    expect(counts, containsAllInOrder([0, 1001, 0]));
    expect(usedToday(), 100);
  });

  test('a late answer is ignored after cancelling', () async {
    final run = suggest();
    await _until(() => requestCount == 1);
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
    File(_videoPath).deleteSync();
    await suggest();
    expect(requestCount, 0);
    expect(uploads, isEmpty);
    expect(status().error, isA<UnreadableFootageException>());
  });
}
