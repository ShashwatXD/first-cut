import 'dart:async';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:video_player/video_player.dart';

import '../config/app_config.dart';
import '../models/models.dart';
import '../models/time_range_constants.dart';
import '../storage/preference_utils.dart';
import 'app_lifecycle_provider.dart';
import 'chats_provider.dart';
import 'editor_constants.dart';

final editorControllerProvider = AsyncNotifierProvider.autoDispose
    .family<EditorController, EditorState, String>(
      EditorController.new,
      // An unsupported file will not start working on a retry.
      retry: (retryCount, error) => null,
    );

class VideoTooLongException implements Exception {
  const VideoTooLongException();
}

class EditorController extends AsyncNotifier<EditorState> {
  EditorController(this.videoPath);

  final String videoPath;

  @protected
  final playhead = ValueNotifier(Duration.zero);

  /// One for each video of the project, by its path.
  @protected
  final players = <String, VideoPlayerController>{};
  VideoEdit? _beforeDrag;
  int _playingIndex = 0;
  bool _isSeeking = false;
  bool _shouldPlayOnReturn = false;

  /// Stays true when a player stops by itself at the end of its video.
  bool _isPlayWanted = false;
  int? _preparedIndex;
  ({VideoPlayerController video, Duration position})? _nextSeek;

  bool get _isDragging => _beforeDrag != null;

  @override
  Future<EditorState> build() async {
    ref
      ..onDispose(() {
        for (final player in players.values) {
          unawaited(player.dispose());
        }
      })
      ..onDispose(playhead.dispose);
    ref.listen(appLifecycleProvider, _onLifecycleChange);

    final chat = ref.read(chatsProvider.notifier).find(videoPath);
    final firstVideo = await _open(videoPath);
    var timeline = Timeline.full(
      firstVideo.value.duration,
      videoPath: videoPath,
      minLength: AppConfig.instance.minTrimLength,
    );
    for (final path in chat?.addedVideos ?? const <String>[]) {
      if (!ref.mounted) break;
      final player = await _open(path);
      timeline = timeline.addVideo(path, player.value.duration);
    }
    if (timeline.videoLength > AppConfig.instance.maxVideoLength) {
      throw const VideoTooLongException();
    }
    if (ref.mounted && chat != null) timeline = timeline.keepParts(chat.parts);

    final edit = VideoEdit(timeline: timeline);
    final source = timeline.videoOf(timeline.parts.first);
    final video = players[source.path] ?? firstVideo;
    if (ref.mounted) await _setLooping();
    if (ref.mounted) await video.seekTo(timeline.start - source.start);
    if (ref.mounted) {
      ref.read(chatsProvider.notifier).create(videoPath, edit);
      _playWhenVisible(video);
    }
    return EditorState(
      video: video,
      frameRatio: firstVideo.value.aspectRatio,
      edit: edit,
      playhead: playhead,
    );
  }

  Future<VideoPlayerController> _open(String path) async {
    final opened = players[path];
    if (opened != null) return opened;
    final player = players[path] = VideoPlayerController.file(File(path));
    try {
      await player.initialize();
    } on Object {
      players.remove(path);
      unawaited(player.dispose());
      rethrow;
    }
    if (ref.mounted) player.addListener(followVideo);
    return player;
  }

  /// One video can start again by itself. With more of them the next one has
  /// to come after it.
  Future<void> _setLooping() => Future.wait([
    for (final player in players.values) player.setLooping(players.length == 1),
  ]);

  Future<void> addVideo(String path) async {
    final player = await _open(path);
    if (!ref.mounted) return;
    final timeline = state.requireValue.timeline;
    final length = player.value.duration;
    if (timeline.videoLength + length > AppConfig.instance.maxVideoLength) {
      throw const VideoTooLongException();
    }
    await _setLooping();
    if (!ref.mounted) return;
    _applyByHand(state.requireValue.timeline.addVideo(path, length));
    final added = state.requireValue.timeline;
    scrubTo(added.startOf(added.parts.length - 1));
  }

  void startDrag() {
    pause();
    _beforeDrag = state.requireValue.edit;
  }

  void moveStart(Duration position, {int index = 0}) {
    final edit = state.requireValue.edit;
    final timeline = edit.timeline.withStart(position, index: index);
    _show(edit.copyWith(timeline: timeline));
    _showPosition(index, timeline.parts[index].start);
  }

  void moveEnd(Duration position, {int? index}) {
    final edit = state.requireValue.edit;
    final timeline = edit.timeline.withEnd(position, index: index);
    final partIndex = index ?? timeline.parts.length - 1;
    _show(edit.copyWith(timeline: timeline));
    _showPosition(partIndex, timeline.parts[partIndex].end);
  }

  Future<void> endDrag({int index = 0}) async {
    final beforeDrag = _beforeDrag;
    if (beforeDrag != null) _addUndoStep(beforeDrag);
    await _showPosition(index, state.requireValue.timeline.parts[index].start);
    if (ref.mounted) _beforeDrag = null;
  }

  void startScrub() => pause();

  void scrubTo(Duration keptTime) {
    final (:index, :position) = state.requireValue.timeline.locate(keptTime);
    unawaited(_showPosition(index, position));
  }

  /// Stops just before the cut that leads to this clip.
  void showCut(int index) {
    pause();
    scrubTo(
      state.requireValue.timeline.startOf(index) -
          TimeRangeConstants.transitionHalf,
    );
  }

  void playCut(int index) {
    scrubTo(
      state.requireValue.timeline.startOf(index) - EditorConstants.beforeCut,
    );
    _playWhenVisible(state.requireValue.video);
  }

  bool split() {
    final timeline = state.requireValue.timeline;
    if (!timeline.canSplitAt(playhead.value)) return false;
    _applyByHand(timeline.splitAt(playhead.value));
    return true;
  }

  void removePart(int index) {
    final timeline = state.requireValue.timeline;
    _applyByHand(timeline.removePart(timeline.parts[index]));
  }

  void movePart(int from, int to) =>
      _applyByHand(state.requireValue.timeline.movePart(from, to));

  void setTransition(int index, PartTransition transition) {
    final timeline = state.requireValue.timeline;
    final part = timeline.parts[index].copyWith(transition: transition);
    _applyByHand(timeline.replacePart(index, part));
  }

  void setEffect(int index, PartEffect effect) {
    final timeline = state.requireValue.timeline;
    final part = timeline.parts[index].copyWith(effect: effect);
    _applyByHand(timeline.replacePart(index, part));
  }

  void _applyByHand(Timeline timeline) {
    final current = state.requireValue;
    if (_isDragging || current.isFinished) return;
    pause();
    _showNearby(current.edit.copyWith(timeline: timeline));
    _addUndoStep(current.edit);
  }

  void apply(VideoEdit edit) {
    final current = state.requireValue;
    if (_isDragging || current.isFinished) return;
    _show(edit);
    scrubTo(Duration.zero);
    _addUndoStep(current.edit);
    _playWhenVisible(state.requireValue.video);
  }

  void undo() {
    final current = state.requireValue;
    if (_isDragging || !current.canUndo) return;
    final steps = [...current.undoSteps];
    _showNearby(steps.removeLast());
    state = AsyncData(
      state.requireValue.copyWith(
        undoSteps: steps,
        redoSteps: [...current.redoSteps, current.edit],
      ),
    );
    _saveEdit();
  }

  void redo() {
    final current = state.requireValue;
    if (_isDragging || !current.canRedo) return;
    final steps = [...current.redoSteps];
    _showNearby(steps.removeLast());
    state = AsyncData(
      state.requireValue.copyWith(
        undoSteps: [...current.undoSteps, current.edit],
        redoSteps: steps,
      ),
    );
    _saveEdit();
  }

  void pause() {
    _isPlayWanted = false;
    unawaited(state.requireValue.video.pause());
  }

  void togglePlayback() {
    final video = state.requireValue.video;
    video.value.isPlaying ? pause() : _play(video);
  }

  Future<void> finish() async {
    await PreferenceUtils.set(PreferenceKeys.isFirstCutDone, true);
    if (!ref.mounted) return;
    state = AsyncData(state.requireValue.copyWith(isFinished: true));
  }

  void reopen() =>
      state = AsyncData(state.requireValue.copyWith(isFinished: false));

  void _addUndoStep(VideoEdit before) {
    final current = state.requireValue;
    if (before == current.edit) return;
    state = AsyncData(
      current.copyWith(
        undoSteps: [...current.undoSteps, before],
        redoSteps: const [],
      ),
    );
    _saveEdit();
  }

  void _saveEdit() => ref
      .read(chatsProvider.notifier)
      .updateEdit(videoPath, state.requireValue.edit);

  /// Stays at the same moment of the video, if the new edit still has it.
  void _showNearby(VideoEdit edit) {
    final before = state.requireValue.timeline;
    final timeline = edit.timeline;
    final keptTime = playhead.value;
    _show(edit);
    scrubTo(timeline.keptTimeOf(before.positionOf(keptTime)) ?? keptTime);
  }

  void _show(VideoEdit edit) {
    _preparedIndex = null;
    state = AsyncData(state.requireValue.copyWith(edit: edit));
  }

  Future<void> _showPosition(int index, Duration position) {
    final current = state.requireValue;
    final timeline = current.timeline;
    final source = timeline.videoOf(timeline.parts[index]);
    final video = players[source.path]!;
    _playingIndex = index;
    _preparedIndex = null;
    playhead.value = timeline.keptTimeIn(index, position);
    if (video != current.video) {
      state = AsyncData(current.copyWith(video: video));
      if (_isPlayWanted) unawaited(video.play());
      unawaited(current.video.pause());
    }
    return _seekTo(video, position - source.start);
  }

  void _onLifecycleChange(AppLifecycleState? previous, AppLifecycleState next) {
    final video = state.value?.video;
    if (video == null) return;

    if (next == AppLifecycleState.resumed) {
      if (_shouldPlayOnReturn) _playWhenVisible(video);
    } else if (video.value.isPlaying) {
      _shouldPlayOnReturn = true;
      unawaited(video.pause());
    }
  }

  void _playWhenVisible(VideoPlayerController video) {
    final isVisible =
        ref.read(appLifecycleProvider) == AppLifecycleState.resumed;
    _shouldPlayOnReturn = !isVisible;
    if (isVisible) _play(video);
  }

  void _play(VideoPlayerController video) {
    _isPlayWanted = true;
    unawaited(video.play());
  }

  /// Moves the playhead with the video, and on to the next part at the end of
  /// each part.
  @visibleForTesting
  void followVideo() {
    final current = state.value;
    if (current == null || _isDragging || _isSeeking) return;
    final video = current.video.value;
    final hasStopped = _isPlayWanted && video.isCompleted && !video.isPlaying;
    // A paused video stays where the user put it, also at the very end.
    if (!video.isPlaying && !hasStopped) return;

    final timeline = current.timeline;
    final parts = timeline.parts;
    final part = parts[_playingIndex];
    final source = timeline.videoOf(part);
    final position = source.start + video.position;
    if (hasStopped) {
      final isAtEnd = position >= part.end - EditorConstants.seekTolerance;
      unawaited(_playPart(isAtEnd ? _nextIndex(parts) : _playingIndex));
      return;
    }

    final overshoot = position - part.end;
    // The player starts again by itself at the end of the video.
    final isRestarted =
        position < part.start - EditorConstants.seekTolerance &&
        part.end == source.end;

    if (isRestarted ||
        (overshoot >= Duration.zero &&
            overshoot < EditorConstants.maxOvershoot)) {
      final next = _nextIndex(parts);
      final isSameVideo = timeline.videoOf(parts[next]) == source;
      if (isSameVideo && parts[next].start == part.end) {
        _playingIndex = next;
      } else {
        unawaited(_showPosition(next, parts[next].start));
        return;
      }
    } else if (overshoot >= EditorConstants.maxOvershoot ||
        position < part.start - EditorConstants.seekTolerance) {
      unawaited(_showPosition(_playingIndex, part.start));
      return;
    }
    playhead.value = timeline.keptTimeIn(_playingIndex, position);
    _prepareNext(timeline);
  }

  int _nextIndex(List<TimeRange> parts) => (_playingIndex + 1) % parts.length;

  Future<void> _playPart(int index) async {
    final part = state.requireValue.timeline.parts[index];
    await _showPosition(index, part.start);
    if (ref.mounted && _isPlayWanted) _play(state.requireValue.video);
  }

  /// Moves the player of the next video to its first picture, so it is ready
  /// when its part begins.
  void _prepareNext(Timeline timeline) {
    final next = _nextIndex(timeline.parts);
    if (next == _preparedIndex) return;
    _preparedIndex = next;
    final part = timeline.parts[next];
    final source = timeline.videoOf(part);
    final player = players[source.path]!;
    if (player == state.requireValue.video) return;
    unawaited(player.seekTo(part.start - source.start));
  }

  /// Runs one seek at a time and skips to the newest position, so a fast drag
  /// does not queue up old seeks.
  Future<void> _seekTo(VideoPlayerController video, Duration position) async {
    _nextSeek = (video: video, position: position);
    if (_isSeeking) return;

    _isSeeking = true;
    try {
      while (ref.mounted && _nextSeek != null) {
        final target = _nextSeek!;
        _nextSeek = null;
        await target.video.seekTo(target.position);
      }
    } finally {
      _isSeeking = false;
    }
  }
}
