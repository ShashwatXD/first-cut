import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/models.dart';
import 'ai_access.dart';
import 'api_provider.dart';
import 'editor_constants.dart';
import 'timeline_frames_provider.dart';
import 'tokens_used_provider.dart';
import 'trim_suggestion_provider.dart';

/// The first frame of a video, small, to show which video was picked.
final firstFrameProvider = FutureProvider.autoDispose
    .family<Uint8List?, String>(
      (ref, videoPath) => readFrame(videoPath, Duration.zero),
    );

final thumbnailProvider = NotifierProvider.autoDispose
    .family<ThumbnailController, AsyncValue<PickedThumbnail?>, String>(
      ThumbnailController.new,
    );

class ThumbnailController extends Notifier<AsyncValue<PickedThumbnail?>> {
  ThumbnailController(this.videoPath);

  final String videoPath;

  @override
  AsyncValue<PickedThumbnail?> build() => const AsyncData(null);

  Future<void> make(Timeline timeline) async {
    if (state.isLoading) return;
    state = const AsyncLoading();
    final left = Completer<void>();
    ref.onDispose(left.complete);
    final thumbnail = await AsyncValue.guard(() => _make(timeline, left));
    if (ref.mounted) state = thumbnail;
  }

  Future<PickedThumbnail?> _make(
    Timeline timeline,
    Completer<void> left,
  ) async {
    final tokensUsed = ref.read(tokensUsedTodayProvider.notifier);
    final llmRepo = ref.read(llmRepoProvider);
    final apiKey = await ref.readAiKey();
    if (left.isCompleted) return null;

    final frames = <TimedFrame>[];
    final count = thumbnailFrameCount(timeline.length);
    for (final keptTime in frameTimes(timeline.length, count)) {
      final time = timeline.positionOf(keptTime);
      final jpeg = await _readFrame(timeline, time);
      if (left.isCompleted) return null;
      if (jpeg != null) frames.add(TimedFrame(time: time, jpeg: jpeg));
    }
    if (frames.isEmpty) throw const UnreadableFootageException();
    ref.checkAiLimit(frames.length * EditRequestConstants.tokensPerFrame);

    final picked = await llmRepo.pickThumbnail(
      apiKey: apiKey,
      frames: frames,
      onUsage: (usage) => tokensUsed.add(usage.total),
      cancelled: left.future,
    );
    final jpeg = await _readFrame(
      timeline,
      picked.frame.time,
      maxHeight: EditorConstants.thumbnailMaxHeight,
      quality: EditorConstants.thumbnailQuality,
    );
    if (jpeg == null) throw const UnreadableFootageException();
    return PickedThumbnail(
      frame: TimedFrame(time: picked.frame.time, jpeg: jpeg),
      reason: picked.reason,
    );
  }
}

Future<Uint8List?> _readFrame(
  Timeline timeline,
  Duration time, {
  int maxHeight = EditorConstants.frameMaxHeight,
  int quality = EditorConstants.frameQuality,
}) {
  final video = timeline.videoAt(time);
  return readFrame(
    video.path,
    time - video.start,
    maxHeight: maxHeight,
    quality: quality,
  );
}

/// One for each second, up to the limit.
int thumbnailFrameCount(Duration length) =>
    (length.inMilliseconds / Duration.millisecondsPerSecond).ceil().clamp(
      1,
      EditorConstants.thumbnailFrameLimit,
    );
