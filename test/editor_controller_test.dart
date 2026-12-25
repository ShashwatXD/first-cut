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
    video: VideoPlayerController.asset('unused'),
    edit: VideoEdit(timeline: Timeline.full(_second * 10, minLength: _second)),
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

    chats().addPrompt(_videoPath, 'keep the end', state().edit);
    editor.setResolution(OutputResolution.ultraHd);
    editor.undo();
    editor.redo();
    container.invalidate(chatsProvider);
    final saved = chats().find(_videoPath)!;
    expect(saved.title, 'keep the end');
    expect(saved.parts, cut.parts);
    expect(saved.resolution, OutputResolution.ultraHd);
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

  test('the resolution is one undo step and keeps the cut', () {
    final cut = state().timeline.withStart(_second * 2);
    editor
      ..apply(VideoEdit(timeline: cut))
      ..setResolution(OutputResolution.ultraHd)
      ..setResolution(OutputResolution.ultraHd);
    expect(state().resolution, OutputResolution.ultraHd);
    expect(state().timeline, cut);

    editor.undo();
    expect(state().resolution, OutputResolution.standard);
    expect(state().timeline, cut);
  });

  test('the AI gets one frame for each second, up to the limit', () {
    expect(aiFrameCount(_second * 0.4), 1);
    expect(aiFrameCount(_second * 12.5), 13);
    expect(aiFrameCount(_second * 300), 60);
  });
}
