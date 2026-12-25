import 'dart:async';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:video_player/video_player.dart';

import '../config/app_config.dart';
import '../models/models.dart';
import '../storage/preference_utils.dart';
import 'app_lifecycle_provider.dart';
import 'chats_provider.dart';
import 'editor_constants.dart';
import 'output_resolution_provider.dart';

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

  VideoEdit? _beforeDrag;
  bool _isSeeking = false;
  bool _shouldPlayOnReturn = false;
  Duration? _nextSeek;

  bool get _isDragging => _beforeDrag != null;

  @override
  Future<EditorState> build() async {
    final config = AppConfig.instance;
    final video = VideoPlayerController.file(File(videoPath));
    ref.onDispose(video.dispose);
    ref.listen(appLifecycleProvider, _onLifecycleChange);

    await video.initialize();
    final videoLength = video.value.duration;
    if (videoLength > config.maxVideoLength) {
      throw const VideoTooLongException();
    }

    if (ref.mounted) {
      await video.setLooping(true);
    }
    if (ref.mounted) {
      video.addListener(_skipRemovedParts);
      _playWhenVisible(video);
    }
    return EditorState(
      video: video,
      edit: _firstEdit(
        Timeline.full(videoLength, minLength: config.minTrimLength),
      ),
    );
  }

  VideoEdit _firstEdit(Timeline full) {
    final chat = ref.read(chatsProvider.notifier).find(videoPath);
    return VideoEdit(
      timeline: chat == null ? full : full.keepParts(chat.parts),
      resolution: chat?.resolution ?? ref.read(outputResolutionProvider),
    );
  }

  void startDrag() {
    final current = state.requireValue;
    _beforeDrag = current.edit;
    unawaited(current.video.pause());
  }

  void moveStart(Duration position) {
    final edit = state.requireValue.edit;
    final timeline = edit.timeline.withStart(position);
    _show(edit.copyWith(timeline: timeline), previewAt: timeline.start);
  }

  void moveEnd(Duration position) {
    final edit = state.requireValue.edit;
    final timeline = edit.timeline.withEnd(position);
    _show(edit.copyWith(timeline: timeline), previewAt: timeline.end);
  }

  Future<void> endDrag() async {
    final beforeDrag = _beforeDrag;
    if (beforeDrag != null) _addUndoStep(beforeDrag);
    final current = state.requireValue;
    await _seekTo(current.timeline.start);
    if (!ref.mounted) return;
    _beforeDrag = null;
    _playWhenVisible(current.video);
  }

  void apply(VideoEdit edit) {
    final current = state.requireValue;
    if (_isDragging || current.isFinished) return;
    _showStep(edit);
    _addUndoStep(current.edit);
    if (edit.timeline != current.timeline) _playWhenVisible(current.video);
  }

  void setResolution(OutputResolution resolution) =>
      apply(state.requireValue.edit.copyWith(resolution: resolution));

  void undo() {
    final current = state.requireValue;
    if (_isDragging || !current.canUndo) return;
    final steps = [...current.undoSteps];
    _showStep(steps.removeLast());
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
    _showStep(steps.removeLast());
    state = AsyncData(
      state.requireValue.copyWith(
        undoSteps: [...current.undoSteps, current.edit],
        redoSteps: steps,
      ),
    );
    _saveEdit();
  }

  void pause() => unawaited(state.requireValue.video.pause());

  void togglePlayback() {
    final video = state.requireValue.video;
    unawaited(video.value.isPlaying ? video.pause() : video.play());
  }

  Future<void> finish() async {
    await PreferenceUtils.set(PreferenceKeys.isFirstCutDone, true);
    if (!ref.mounted) return;
    state = AsyncData(state.requireValue.copyWith(isFinished: true));
  }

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

  void _showStep(VideoEdit edit) {
    final isCutChanged = edit.timeline != state.requireValue.timeline;
    _show(edit, previewAt: isCutChanged ? edit.timeline.start : null);
  }

  void _show(VideoEdit edit, {required Duration? previewAt}) {
    state = AsyncData(state.requireValue.copyWith(edit: edit));
    if (previewAt != null) unawaited(_seekTo(previewAt));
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
    if (isVisible) unawaited(video.play());
  }

  void _skipRemovedParts() {
    final current = state.value;
    if (current == null || _isDragging || _isSeeking) return;

    final target = current.timeline.jumpFrom(
      current.video.value.position,
      tolerance: EditorConstants.seekTolerance,
    );
    if (target != null) unawaited(_seekTo(target));
  }

  /// Runs one seek at a time and skips to the newest position, so a fast drag
  /// does not queue up old seeks.
  Future<void> _seekTo(Duration position) async {
    _nextSeek = position;
    if (_isSeeking) return;

    _isSeeking = true;
    try {
      while (ref.mounted && _nextSeek != null) {
        final target = _nextSeek!;
        _nextSeek = null;
        await state.requireValue.video.seekTo(target);
      }
    } finally {
      _isSeeking = false;
    }
  }
}
