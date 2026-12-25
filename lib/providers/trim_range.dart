import 'package:flutter/foundation.dart';

/// The part of the video that is kept.
@immutable
class TrimRange {
  const TrimRange._({
    required this.start,
    required this.end,
    required this.videoLength,
    required this.minLength,
  });

  /// Keeps the whole video. A video shorter than [minLength] cannot be trimmed.
  factory TrimRange.full(Duration videoLength, {required Duration minLength}) =>
      TrimRange._(
        start: Duration.zero,
        end: videoLength,
        videoLength: videoLength,
        minLength: minLength < videoLength ? minLength : videoLength,
      );

  final Duration start;
  final Duration end;
  final Duration videoLength;
  final Duration minLength;

  Duration get length => end - start;

  TrimRange withStart(Duration newStart) =>
      _copyWith(start: _clamp(newStart, Duration.zero, end - minLength));

  TrimRange withEnd(Duration newEnd) =>
      _copyWith(end: _clamp(newEnd, start + minLength, videoLength));

  TrimRange withRange(Duration newStart, Duration newEnd) => TrimRange.full(
    videoLength,
    minLength: minLength,
  ).withStart(newStart).withEnd(newEnd);

  TrimRange _copyWith({Duration? start, Duration? end}) => TrimRange._(
    start: start ?? this.start,
    end: end ?? this.end,
    videoLength: videoLength,
    minLength: minLength,
  );

  static Duration _clamp(Duration value, Duration lowest, Duration highest) {
    if (value < lowest) return lowest;
    if (value > highest) return highest;
    return value;
  }
}
