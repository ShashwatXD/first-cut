import 'package:flutter/foundation.dart';

import 'time_range.dart';

class InvalidEditException implements Exception {
  const InvalidEditException(this.reason);

  final String reason;

  @override
  String toString() => 'InvalidEditException($reason)';
}

/// The parts of the video that are kept, in order and without overlaps.
/// Every edit, by hand or by the AI, goes through [keepParts].
@immutable
class Timeline {
  const Timeline._({
    required this.parts,
    required this.videoLength,
    required this.minLength,
  });

  factory Timeline.full(Duration videoLength, {required Duration minLength}) =>
      Timeline._(
        parts: [TimeRange(start: Duration.zero, end: videoLength)],
        videoLength: videoLength,
        minLength: minLength < videoLength ? minLength : videoLength,
      );

  final List<TimeRange> parts;
  final Duration videoLength;
  final Duration minLength;

  Duration get start => parts.first.start;
  Duration get end => parts.last.end;
  Duration get length =>
      parts.fold(Duration.zero, (total, part) => total + part.length);

  Timeline keepParts(List<TimeRange> newParts) {
    if (newParts.isEmpty) {
      throw const InvalidEditException('Nothing would be left of the video.');
    }
    final sorted = [for (final part in newParts) _fit(part)]
      ..sort((a, b) => a.start.compareTo(b.start));
    final merged = [sorted.first];
    for (final part in sorted.skip(1)) {
      final last = merged.last;
      if (part.start > last.end) {
        merged.add(part);
      } else if (part.end > last.end) {
        merged.last = TimeRange(start: last.start, end: part.end);
      }
    }
    return Timeline._(
      parts: List.unmodifiable(merged),
      videoLength: videoLength,
      minLength: minLength,
    );
  }

  Timeline removePart(TimeRange removed) {
    _check(removed);
    return keepParts([
      for (final part in parts)
        for (final rest in [
          TimeRange(start: part.start, end: _earlier(part.end, removed.start)),
          TimeRange(start: _later(part.start, removed.end), end: part.end),
        ])
          if (rest.length >= minLength) rest,
    ]);
  }

  Timeline withStart(Duration newStart) {
    final first = parts.first;
    final start = _clamp(newStart, Duration.zero, first.end - minLength);
    return keepParts([
      TimeRange(start: start, end: first.end),
      ...parts.skip(1),
    ]);
  }

  Timeline withEnd(Duration newEnd) {
    final last = parts.last;
    final end = _clamp(newEnd, last.start + minLength, videoLength);
    return keepParts([
      ...parts.take(parts.length - 1),
      TimeRange(start: last.start, end: end),
    ]);
  }

  /// Where a moment of the finished cut is in the original video.
  Duration positionOf(Duration keptTime) {
    var left = keptTime;
    for (final part in parts) {
      if (left < part.length) return part.start + left;
      left -= part.length;
    }
    return end;
  }

  Duration? jumpFrom(Duration position, {required Duration tolerance}) {
    for (final part in parts) {
      if (position < part.start - tolerance) return part.start;
      if (position < part.end) return null;
    }
    return start;
  }

  TimeRange _fit(TimeRange part) {
    _check(part);
    final start = _clamp(part.start, Duration.zero, videoLength - minLength);
    return TimeRange(
      start: start,
      end: _clamp(part.end, start + minLength, videoLength),
    );
  }

  void _check(TimeRange part) {
    if (part.end <= part.start) {
      throw const InvalidEditException('A part must end after it starts.');
    }
    if (part.start >= videoLength || part.end <= Duration.zero) {
      throw const InvalidEditException('A part is outside the video.');
    }
  }

  @override
  bool operator ==(Object other) =>
      other is Timeline &&
      other.videoLength == videoLength &&
      other.minLength == minLength &&
      listEquals(other.parts, parts);

  @override
  int get hashCode =>
      Object.hash(videoLength, minLength, Object.hashAll(parts));

  static Duration _earlier(Duration a, Duration b) => a < b ? a : b;

  static Duration _later(Duration a, Duration b) => a > b ? a : b;

  static Duration _clamp(Duration value, Duration lowest, Duration highest) =>
      _earlier(_later(value, lowest), highest);
}
