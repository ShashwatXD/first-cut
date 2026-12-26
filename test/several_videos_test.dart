import 'package:first_cut/providers/providers.dart';
import 'package:first_cut/storage/preference_utils.dart';
import 'package:first_cut/tools/editor_tools.dart';
import 'package:first_cut/tools/tool_handler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:video_player/video_player.dart';

const _first = '/first.mp4';
const _second = '/second.mp4';
const _oneSecond = Duration(seconds: 1);

class _FakePlayer extends VideoPlayerController {
  _FakePlayer(Duration length) : super.asset('unused') {
    value = VideoPlayerValue(duration: length);
  }

  void playTo(Duration position, {bool isCompleted = false}) =>
      value = value.copyWith(
        position: position,
        isPlaying: !isCompleted,
        isCompleted: isCompleted,
      );

  @override
  Future<void> seekTo(Duration position) async =>
      value = value.copyWith(position: position, isCompleted: false);

  @override
  Future<void> play() async => value = value.copyWith(isPlaying: true);

  @override
  Future<void> pause() async => value = value.copyWith(isPlaying: false);
}

class _FakeEditor extends EditorController {
  _FakeEditor() : super(_first);

  _FakePlayer player(String path) => players[path]! as _FakePlayer;

  void addPlayer(String path, Duration length) =>
      players[path] = _FakePlayer(length);

  @override
  Future<EditorState> build() async {
    players[_second] = _FakePlayer(_oneSecond * 8);
    return EditorState(
      video: players[_first] = _FakePlayer(_oneSecond * 12),
      frameRatio: 1,
      edit: VideoEdit(
        timeline: Timeline.full(
          _oneSecond * 12,
          videoPath: _first,
          minLength: _oneSecond,
        ),
      ),
      playhead: playhead,
    );
  }
}

TimeRange _range(int start, int end) =>
    TimeRange(start: _oneSecond * start, end: _oneSecond * end);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final both = Timeline.full(
    _oneSecond * 12,
    videoPath: _first,
    minLength: _oneSecond,
  ).addVideo(_second, _oneSecond * 8);

  group('timeline', () {
    test('a new video is the last part', () {
      expect(both.parts, [_range(0, 12), _range(12, 20)]);
      expect(both.videoOf(both.parts.last).path, _second);
      expect(both.length, _oneSecond * 20);
    });

    test('a part never reaches into another video', () {
      final cut = both.keepParts([_range(8, 15), _range(13, 18)]);
      expect(cut.parts, [_range(8, 12), _range(13, 18)]);
      expect(cut.withEnd(_oneSecond * 14, index: 0).parts.first, _range(8, 12));
      expect(
        cut.withStart(_oneSecond * 9, index: 1).parts.last,
        _range(12, 18),
      );
    });
  });

  group('AI tools', () {
    Timeline run(String tool, Map<String, dynamic> arguments) =>
        ToolHandler(editorTools).run(VideoEdit(timeline: both), [
          ToolCall(id: '1', name: tool, arguments: arguments),
        ]).timeline;

    test('times count from the start of each video', () {
      final timeline = run('keep_parts', {
        'parts': [
          {'video': 2, 'start_seconds': 1, 'end_seconds': 4},
          {'video': 1, 'start_seconds': 0, 'end_seconds': 3},
        ],
      });
      expect(timeline.parts, [_range(13, 16), _range(0, 3)]);
      expect(
        run('remove_part', {
          'video': 2,
          'start_seconds': 0,
          'end_seconds': 99,
        }).parts,
        [_range(0, 12)],
      );
    });

    test('a wrong or missing video changes nothing', () {
      final wrongVideos = [
        <String, dynamic>{},
        {'video': 0},
        {'video': 3},
      ];
      for (final video in wrongVideos) {
        expect(
          () => run('remove_part', {
            ...video,
            'start_seconds': 0,
            'end_seconds': 3,
          }),
          throwsA(isA<ToolCallException>()),
        );
      }
      expect(
        () => run('remove_part', {
          'video': 2,
          'start_seconds': 9,
          'end_seconds': 11,
        }),
        throwsA(isA<ToolCallException>()),
      );
    });

    test('the request names the video of each part', () {
      final request = EditRequest(
        prompt: 'shorter',
        edit: VideoEdit(timeline: both),
        videos: const [
          UploadedVideo(uri: 'one', mimeType: 'video/mp4'),
          UploadedVideo(uri: 'two', mimeType: 'video/mp4'),
        ],
        selectedPart: both.parts.last,
        playhead: _oneSecond * 15,
      );
      final content = [
        for (final item in request.toJson()['content']! as List)
          (item as Map)['text'] ?? item['uri'],
      ];
      expect(content, [
        'Video 1, length 12.00s',
        'one',
        'Video 2, length 8.00s',
        'two',
        'The cut now:\n'
            'Clip 1: 0.00s to 12.00s in the cut = video 1, 0.00s to 12.00s\n'
            'Clip 2: 12.00s to 20.00s in the cut = video 2, 0.00s to 8.00s\n'
            'Selected: clip 2\n'
            'Playhead: 15.00s in the cut = video 2 at 3.00s',
        'Request: shorter',
      ]);
    });
  });

  group('editor', () {
    final provider = editorControllerProvider(_first);
    late ProviderContainer container;
    late _FakeEditor editor;
    EditorState state() => container.read(provider).requireValue;
    _FakePlayer player(String path) => editor.player(path);

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      await PreferenceUtils.init();
      container = ProviderContainer.test(
        overrides: [provider.overrideWith(_FakeEditor.new)],
      );
      container.listen(provider, (_, _) {});
      await container.read(provider.future);
      editor = container.read(provider.notifier) as _FakeEditor;
      container.read(chatsProvider.notifier).create(_first, state().edit);
      await editor.addVideo(_second);
    });

    test('shows the added video, saves it, and undo takes it away', () {
      expect(state().timeline, both);
      expect(state().video, player(_second));
      expect(state().playhead.value, _oneSecond * 12);
      container.invalidate(chatsProvider);
      final saved = container.read(chatsProvider).single;
      expect(saved.addedVideos, [_second]);

      editor.undo();
      expect(state().timeline.videos, hasLength(1));
      expect(state().video, player(_first));
    });

    test('plays from one video into the next, and back to the start', () async {
      editor
        ..scrubTo(_oneSecond * 11)
        ..togglePlayback();
      await pumpEventQueue();
      expect(state().video, player(_first));
      player(_first).playTo(_oneSecond * 11.5);
      editor.followVideo();

      player(_first).playTo(_oneSecond * 12, isCompleted: true);
      editor.followVideo();
      await pumpEventQueue();
      expect(state().video, player(_second));
      expect(player(_second).value.isPlaying, isTrue);
      expect(player(_first).value.isPlaying, isFalse);
      expect(state().playhead.value, _oneSecond * 12);

      player(_second).playTo(_oneSecond * 8, isCompleted: true);
      editor.followVideo();
      await pumpEventQueue();
      expect(state().video, player(_first));
      expect(player(_first).value.position, Duration.zero);
      expect(player(_first).value.isPlaying, isTrue);
    });

    test('stays paused at the end of a video', () async {
      editor
        ..pause()
        ..scrubTo(_oneSecond * 11);
      await pumpEventQueue();
      player(_first).playTo(_oneSecond * 12, isCompleted: true);
      editor.followVideo();
      await pumpEventQueue();
      expect(state().video, player(_first));
    });

    test('a video that is too long is refused', () async {
      editor.addPlayer('/long.mp4', _oneSecond * 300);
      await expectLater(
        editor.addVideo('/long.mp4'),
        throwsA(isA<VideoTooLongException>()),
      );
      expect(state().timeline, both);
    });
  });
}
