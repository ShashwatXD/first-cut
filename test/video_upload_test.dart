import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:first_cut/api/api_client.dart';
import 'package:first_cut/api/api_exception.dart';
import 'package:first_cut/api/llm/llm_repo.dart';
import 'package:first_cut/api/llm/llm_service.dart';
import 'package:first_cut/models/models.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

/// Sends every request to a real server on this computer.
class _LocalClient extends http.BaseClient {
  _LocalClient(this.port);

  final int port;
  final _client = http.Client();

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) {
    final url = request.url.replace(
      scheme: 'http',
      host: 'localhost',
      port: port,
    );
    final abortTrigger = (request as http.Abortable).abortTrigger;
    final copy =
        http.AbortableStreamedRequest(
            request.method,
            url,
            abortTrigger: abortTrigger,
          )
          ..headers.addAll(request.headers)
          ..contentLength = request.contentLength;
    unawaited(request.finalize().pipe(copy.sink));
    return _client.send(copy);
  }

  @override
  void close() => _client.close();
}

void main() {
  const size = 8 * 1024 * 1024;
  late Directory folder;
  late File video;
  late HttpServer server;
  late _LocalClient client;
  late List<String> states;
  late List<String> requests;
  late BytesBuilder received;
  Completer<void>? holdUpload;

  setUp(() async {
    folder = Directory.systemTemp.createTempSync('first_cut_upload');
    video = File('${folder.path}/holiday.mov')
      ..writeAsBytesSync(
        Uint8List.fromList(List.generate(size, (i) => i % 251)),
      );
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    client = _LocalClient(server.port);
    states = ['PROCESSING', 'ACTIVE'];
    requests = [];
    received = BytesBuilder(copy: false);
    holdUpload = null;
    server.listen((request) async {
      requests.add('${request.method} ${request.uri.path}');
      final response = request.response;
      if (request.uri.path == '/upload/v1beta/files') {
        await request.drain<void>();
        response.headers.set('x-goog-upload-url', 'https://example.com/bytes');
        response.write('{}');
      } else {
        try {
          await for (final chunk in request) {
            received.add(chunk);
            if (holdUpload case final hold?) await hold.future;
          }
        } on HttpException {
          return; // The app stopped the upload.
        }
        final details = {
          'name': 'files/abc',
          'uri': 'https://example.com/files/abc',
          'state': states.removeAt(0),
        };
        response.write(
          jsonEncode(request.method == 'GET' ? details : {'file': details}),
        );
      }
      await response.close();
    });
  });

  tearDown(() async {
    client.close();
    await server.close(force: true);
    folder.deleteSync(recursive: true);
  });

  Future<UploadedVideo> upload({
    void Function(double progress)? onProgress,
    Future<void>? cancelled,
  }) =>
      LlmRepo(
        LlmService(ApiClient(client)),
        model: 'model',
        smallModel: 'small',
      ).uploadVideo(
        apiKey: 'key',
        file: video,
        onProgress: onProgress ?? (_) {},
        cancelled: cancelled,
      );

  Matcher failsWith(ApiFailure failure) => throwsA(
    isA<ApiException>().having((error) => error.failure, 'failure', failure),
  );

  test('sends every byte and waits until the video is ready', () async {
    final progress = <double>[];
    final uploaded = await upload(onProgress: progress.add);

    expect(received.takeBytes(), video.readAsBytesSync());
    expect(progress.length, greaterThan(10));
    expect(progress.last, 1);
    expect(uploaded.uri, 'https://example.com/files/abc');
    expect(uploaded.mimeType, 'video/mov');
    expect(requests, [
      'POST /upload/v1beta/files',
      'POST /bytes',
      'GET /v1beta/files/abc',
    ]);
  });

  test('a video that Gemini cannot read is an error', () async {
    states = ['FAILED'];
    await expectLater(upload(), failsWith(ApiFailure.badResponse));
  });

  test('stopping ends the upload early', () async {
    final hold = holdUpload = Completer<void>();
    final stop = Completer<void>();
    final result = expectLater(
      upload(cancelled: stop.future),
      failsWith(ApiFailure.cancelled),
    );
    while (received.isEmpty) {
      await Future<void>.delayed(const Duration(milliseconds: 5));
    }
    stop.complete();
    await result;
    hold.complete();
    expect(received.length, lessThan(size));
  });
}
