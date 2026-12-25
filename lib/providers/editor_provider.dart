import 'dart:async';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:video_player/video_player.dart';

import '../config/app_config.dart';
import '../storage/preference_utils.dart';
import 'app_lifecycle_provider.dart';
import 'editor_constants.dart';
import 'trim_range.dart';

final editorControllerProvider = AsyncNotifierProvider.autoDispose
    .family<EditorController, EditorState, String>(
      EditorController.new,
      // An unsupported file will not start working on a retry.
      retry: (retryCount, error) => null,
    );

class VideoTooLongException implements Exception {
  const VideoTooLongException();
}

@immutable
class EditorState {
  const EditorState({
    required this.video,
    required this.trim,
    this.isFinished = false,
  });

  final VideoPlayerController video;
  final TrimRange trim;
  final bool isFinished;

  EditorState copyWith({TrimRange? trim, bool? isFinished}) => EditorState(
    video: video,
    trim: trim ?? this.trim,
    isFinished: isFinished ?? this.isFinished,
  );
}

class EditorController extends AsyncNotifier<EditorState> {
  EditorController(this.videoPath);

  final String videoPath;

  bool _isDragging = false;
  bool _isSeeking = false;
  bool _shouldPlayOnReturn = false;
  Duration? _nextSeek;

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
      video.addListener(_keepInsideTrim);
      _playWhenVisible(video);
    }
    return EditorState(
      video: video,
      trim: TrimRange.full(videoLength, minLength: config.minTrimLength),
    );
  }

  void startDrag() {
    _isDragging = true;
    unawaited(state.requireValue.video.pause());
  }

  void moveStart(Duration position) {
    final trim = state.requireValue.trim.withStart(position);
    _updateTrim(trim, previewAt: trim.start);
  }

  void moveEnd(Duration position) {
    final trim = state.requireValue.trim.withEnd(position);
    _updateTrim(trim, previewAt: trim.end);
  }

  Future<void> endDrag() async {
    final current = state.requireValue;
    await _seekTo(current.trim.start);
    if (!ref.mounted) return;
    _isDragging = false;
    _playWhenVisible(current.video);
  }

  /// Ignored if the user is dragging or already finished.
  void applyTrim(Duration start, Duration end) {
    final current = state.requireValue;
    if (_isDragging || current.isFinished) return;
    final trim = current.trim.withRange(start, end);
    _updateTrim(trim, previewAt: trim.start);
    _playWhenVisible(current.video);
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

  void _updateTrim(TrimRange trim, {required Duration previewAt}) {
    state = AsyncData(state.requireValue.copyWith(trim: trim));
    unawaited(_seekTo(previewAt));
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

  void _keepInsideTrim() {
    final current = state.value;
    if (current == null || _isDragging || _isSeeking) return;

    final position = current.video.value.position;
    final isOutside =
        position >= current.trim.end ||
        position < current.trim.start - EditorConstants.seekTolerance;
    if (isOutside) unawaited(_seekTo(current.trim.start));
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
