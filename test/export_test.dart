import 'dart:async';

import 'package:first_cut/export/export_constants.dart';
import 'package:first_cut/export/export_exception.dart';
import 'package:first_cut/providers/providers.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

const _videoPath = '/video.mp4';
const _second = Duration(seconds: 1);
const _channel = MethodChannel(ExportConstants.channel);

void main() {
  final messenger =
      TestWidgetsFlutterBinding.ensureInitialized().defaultBinaryMessenger;
  final provider = exportProvider(_videoPath);
  final timeline =
      Timeline.full(
        videoPath: '/video.mp4',
        _second * 10,
        minLength: _second,
      ).keepParts([
        TimeRange(start: _second, end: _second * 3),
        TimeRange(start: _second * 6, end: _second * 8),
      ]);
  late ProviderContainer container;
  late List<MethodCall> calls;
  late Completer<Object?> answer;

  ExportStatus status() => container.read(provider);
  Future<void> start() => container.read(provider.notifier).start(timeline);
  Iterable<String> methods() => calls.map((call) => call.method);

  setUp(() {
    calls = [];
    answer = Completer();
    messenger.setMockMethodCallHandler(_channel, (call) async {
      calls.add(call);
      return call.method == 'export' ? answer.future : null;
    });
    container = ProviderContainer.test();
    container.listen(provider, (_, _) {});
  });

  test('sends every kept part and gives back the file', () async {
    final run = start();
    await pumpEventQueue();
    expect(calls.single.arguments, {
      'path': _videoPath,
      'parts': [
        {
          'path': _videoPath,
          'startMs': 1000,
          'endMs': 3000,
          'coverIn': 0,
          'coverOut': 0,
          'colors': PartEffect.none.matrix,
        },
        {
          'path': _videoPath,
          'startMs': 6000,
          'endMs': 8000,
          'coverIn': 0,
          'coverOut': 0,
          'colors': PartEffect.none.matrix,
        },
      ],
      'coverMs': 300,
    });

    await messenger.handlePlatformMessage(
      ExportConstants.channel,
      _channel.codec.encodeMethodCall(const MethodCall('progress', 0.42)),
      (_) {},
    );
    expect((status() as ExportRunning).progress, 0.42);

    answer.complete({
      'path': '/cut.mp4',
      'width': 1080,
      'height': 1920,
      'bytes': 5000000,
      'canSaveToGallery': true,
    });
    await run;
    expect((status() as ExportDone).video.path, '/cut.mp4');
  });

  test('reports why it failed, and can try again', () async {
    answer.completeError(PlatformException(code: 'no_space'));
    await start();
    final error = (status() as ExportFailed).error as ExportException;
    expect(error.failure, ExportFailure.noSpace);

    answer = Completer();
    unawaited(start());
    expect(status(), isA<ExportRunning>());
  });

  test('stopping ends the native work and ignores its answer', () async {
    final run = start();
    await pumpEventQueue();
    container.read(provider.notifier).cancel();
    answer.completeError(PlatformException(code: 'cancelled'));
    await run;
    expect(status(), isA<ExportIdle>());
    expect(methods(), ['export', 'cancel']);
  });

  test('leaving the editor stops the export', () async {
    unawaited(start());
    await pumpEventQueue();
    container.dispose();
    await pumpEventQueue();
    expect(methods(), ['export', 'cancel']);
  });
}
