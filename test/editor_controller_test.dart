import 'package:first_cut/providers/providers.dart';
import 'package:first_cut/storage/preference_utils.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:video_player/video_player.dart';

const _videoPath = '/video.mp4';
const _second = Duration(seconds: 1);

class _FakeEditor extends EditorController {
  _FakeEditor() : super(_videoPath);

  @override
  Future<EditorState> build() async => EditorState(
    video: players[_videoPath] = VideoPlayerController.asset('unused'),
    frameRatio: 1,
    edit: VideoEdit(
      timeline: Timeline.full(
        videoPath: '/video.mp4',
        _second * 10,
        minLength: _second,
      ),
    ),
    playhead: playhead,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final provider = editorControllerProvider(_videoPath);
  late ProviderContainer container;
  late EditorController editor;

  EditorState state() => container.read(provider).requireValue;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await PreferenceUtils.init();
    container = ProviderContainer.test(
      overrides: [provider.overrideWith(_FakeEditor.new)],
    );
    container.listen(provider, (_, _) {});
    await container.read(provider.future);
    editor = container.read(provider.notifier);
  });

  test('undo and redo walk through the edits', () {
    final full = state().timeline;
    final cut = full.removePart(
      TimeRange(start: _second * 4, end: _second * 6),
    );
    editor.apply(VideoEdit(timeline: cut));
    expect(state().timeline, cut);

    editor.undo();
    expect(state().timeline, full);
    expect(state().canUndo, isFalse);

    editor.redo();
    expect(state().timeline, cut);
    expect(state().canRedo, isFalse);
  });

  test('a later edit by hand is saved in the chat', () {
    ChatsController chats() => container.read(chatsProvider.notifier);
    final cut = state().timeline.withStart(_second * 2);
    editor.apply(VideoEdit(timeline: cut));
    expect(chats().find(_videoPath), isNull);

    chats().addTurn(
      _videoPath,
      const ChatTurn(prompt: 'keep the end'),
      state().edit,
    );
    final shorter = cut.withEnd(_second * 8);
    editor.apply(VideoEdit(timeline: shorter));
    container.invalidate(chatsProvider);
    final saved = chats().find(_videoPath)!;
    expect(saved.title, 'keep the end');
    expect(saved.parts, shorter.parts);
  });

  test('a whole drag is one undo step', () async {
    final full = state().timeline;
    editor
      ..startDrag()
      ..moveStart(_second)
      ..moveStart(_second * 2)
      ..moveStart(_second * 3);
    await editor.endDrag();
    expect(state().timeline.start, _second * 3);

    editor.undo();
    expect(state().timeline, full);
  });

  test('a drag that changes nothing adds no step', () async {
    editor.startDrag();
    await editor.endDrag();
    expect(state().canUndo, isFalse);
  });

  test('a new edit clears redo', () {
    final full = state().timeline;
    editor
      ..apply(VideoEdit(timeline: full.withStart(_second)))
      ..undo()
      ..apply(VideoEdit(timeline: full.withEnd(_second * 5)));
    expect(state().canRedo, isFalse);
  });

  test('split, move, effect and transition each undo in one step', () {
    editor.scrubTo(_second * 4);
    expect(editor.split(), isTrue);
    final split = state().timeline;
    expect(split.parts.length, 2);
    expect(state().playhead.value, _second * 4);

    editor
      ..movePart(1, 0)
      ..setEffect(0, PartEffect.warm)
      ..setTransition(1, PartTransition.fadeBlack);
    expect(state().timeline.parts.first.start, _second * 4);
    expect(state().timeline.parts.first.effect, PartEffect.warm);
    expect(state().timeline.transitionBefore(1), PartTransition.fadeBlack);

    editor
      ..undo()
      ..undo()
      ..undo();
    expect(state().timeline, split);
  });

  group('playback', () {
    void playTo(num seconds) {
      final video = state().video;
      video.value = video.value.copyWith(
        isPlaying: true,
        position: _second * seconds,
      );
      editor.followVideo();
    }

    Future<double> playheadAfter(num seconds) async {
      playTo(seconds);
      await pumpEventQueue();
      return state().playhead.value.inMilliseconds / 1000;
    }

    test(
      'goes from clip to clip in their new order, then starts again',
      () async {
        editor.apply(
          VideoEdit(
            timeline: state().timeline.splitAt(_second * 4).movePart(1, 0),
          ),
        );
        await pumpEventQueue();
        expect(await playheadAfter(4.5), 0.5);
        expect(await playheadAfter(9.9), 5.9);
        expect(await playheadAfter(10), 6);
        expect(await playheadAfter(1), 7);
        expect(await playheadAfter(4.05), 0.05);
      },
    );

    test('goes on when the player starts the video again by itself', () async {
      editor.apply(
        VideoEdit(
          timeline: state().timeline.splitAt(_second * 4).movePart(1, 0),
        ),
      );
      await pumpEventQueue();
      expect(await playheadAfter(9.9), 5.9);
      expect(await playheadAfter(0.02), 6);
    });

    test('plays over a split without a jump, and skips what is gone', () async {
      final split = state().timeline.splitAt(_second * 4).splitAt(_second * 7);
      editor.apply(VideoEdit(timeline: split));
      await pumpEventQueue();
      expect(await playheadAfter(4.1), 4.1);

      editor.apply(VideoEdit(timeline: split.removePart(split.parts[1])));
      await pumpEventQueue();
      expect(await playheadAfter(4.1), 4);
      expect(await playheadAfter(7.5), 4.5);
    });
  });

  test('a split close to an edge does nothing', () {
    editor.scrubTo(_second * 0.5);
    expect(editor.split(), isFalse);
    expect(state().canUndo, isFalse);
  });

  test('the playhead stays on its picture after an edit', () {
    editor
      ..scrubTo(_second * 4)
      ..split()
      ..scrubTo(_second * 7)
      ..removePart(0);
    expect(state().playhead.value, _second * 3);
    expect(state().timeline.positionOf(_second * 3), _second * 7);
  });

  test('a project without a prompt is saved too', () {
    container.read(chatsProvider.notifier).create(_videoPath, state().edit);
    editor
      ..scrubTo(_second * 4)
      ..split();
    container.invalidate(chatsProvider);
    final saved = container.read(chatsProvider).single;
    expect(saved.title, isNull);
    expect(saved.parts.length, 2);
  });

  test('a thumbnail looks at one frame for each second, up to the limit', () {
    expect(thumbnailFrameCount(_second * 0.4), 1);
    expect(thumbnailFrameCount(_second * 4.5), 5);
    expect(thumbnailFrameCount(_second * 300), 12);
  });
}
