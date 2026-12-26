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

void main() {
  const second = Duration(seconds: 1);
  const channel = MethodChannel('plugins.justsoft.xyz/video_thumbnail');
  final messenger =
      TestWidgetsFlutterBinding.ensureInitialized().defaultBinaryMessenger;
  final provider = thumbnailProvider('/video.mp4');
  final cut =
      Timeline.full(
        videoPath: '/video.mp4',
        second * 10,
        minLength: second,
      ).keepParts([
        TimeRange(start: second * 2, end: second * 4),
        TimeRange(start: second * 6, end: second * 8),
      ]);
  late List<Map<Object?, Object?>> reads;
  late ProviderContainer container;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({'gemini_api_key': 'test'});
    await PreferenceUtils.init();
    reads = [];
    messenger.setMockMethodCallHandler(channel, (call) async {
      reads.add(call.arguments as Map<Object?, Object?>);
      return Uint8List.fromList([1]);
    });
    final client = MockClient(
      (_) async => http.Response(
        jsonEncode({
          'steps': [
            {
              'type': 'function_call',
              'id': 'call-1',
              'name': 'pick_frame',
              'arguments': {'frame': 3, 'reason': 'Sharp and bright.'},
            },
          ],
          'usage': {'total_input_tokens': 70},
        }),
        200,
      ),
    );
    container = ProviderContainer.test(
      overrides: [apiClientProvider.overrideWithValue(ApiClient(client))],
    );
    container.listen(provider, (_, _) {});
  });

  test(
    'picks a frame from the kept parts and reads it again, larger',
    () async {
      await container.read(provider.notifier).make(cut);
      final thumbnail = container.read(provider).requireValue!;
      expect(thumbnail.frame.time, second * 6.5);
      expect(thumbnail.reason, 'Sharp and bright.');
      expect(
        [for (final read in reads) read['timeMs']],
        [2500, 3500, 6500, 7500, 6500],
      );
      expect(reads.last['maxh'], greaterThan(reads.first['maxh']! as int));
      expect(container.read(tokensUsedTodayProvider), 70);
    },
  );

  test('asks for nothing without a key', () async {
    FlutterSecureStorage.setMockInitialValues({});
    await container.read(provider.notifier).make(cut);
    final error = container.read(provider).error! as ApiException;
    expect(error.failure, ApiFailure.missingKey);
    expect(reads, isEmpty);
  });
}
