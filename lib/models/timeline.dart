import 'package:flutter/foundation.dart';

import 'part_transition.dart';
import 'source_video.dart';
import 'time_range.dart';
import 'time_range_constants.dart';

class InvalidEditException implements Exception {
  const InvalidEditException(this.reason);

  final String reason;

  @override
  String toString() => 'InvalidEditException($reason)';
}

/// The parts of the videos that are kept, in the order they play. They never
/// overlap, but they can touch, because a split makes two parts that do. Each
/// part is from one video.
///
/// A kept time counts from the start of the finished cut.
/// Every edit, by hand or by the AI, goes through [keepParts].
@immutable
class Timeline {
  const Timeline._({
    required this.parts,
    required this.videos,
    required this.minLength,
  });

  factory Timeline.full(
    Duration videoLength, {
    required String videoPath,
    required Duration minLength,
  }) => Timeline._(
    parts: [TimeRange(start: Duration.zero, end: videoLength)],
    videos: [
      SourceVideo(path: videoPath, start: Duration.zero, length: videoLength),
    ],
    minLength: _earlier(minLength, videoLength),
  );

  final List<TimeRange> parts;
  final List<SourceVideo> videos;
  final Duration minLength;

  /// All videos together.
  Duration get videoLength => videos.last.end;

  Duration get start => parts.first.start;
  Duration get end => parts.last.end;
  Duration get length =>
      parts.fold(Duration.zero, (total, part) => total + part.length);

  Timeline keepParts(List<TimeRange> newParts) {
    if (newParts.isEmpty) {
      throw const InvalidEditException('Nothing would be left of the video.');
    }
    final merged = <TimeRange>[];
    for (final part in newParts) {
      _add(merged, _fit(part));
    }
    return Timeline._(
      parts: List.unmodifiable(merged),
      videos: videos,
      minLength: minLength,
    );
  }

  /// The whole new video becomes the last part.
  Timeline addVideo(String path, Duration length) {
    final video = SourceVideo(path: path, start: videoLength, length: length);
    return Timeline._(
      parts: parts,
      videos: List.unmodifiable([...videos, video]),
      minLength: _earlier(minLength, length),
    ).keepParts([...parts, TimeRange(start: video.start, end: video.end)]);
  }

  SourceVideo videoOf(TimeRange part) => videoAt(part.start);

  SourceVideo videoAt(Duration position) => videos.lastWhere(
    (video) => video.start <= position,
    orElse: () => videos.first,
  );

  /// Turns times inside one video, which counts from 1, into a part.
  TimeRange partOfVideo(int number, TimeRange times) {
    if (number < 1 || number > videos.length) {
      throw InvalidEditException('There is no video $number.');
    }
    final video = videos[number - 1];
    _check(times, video.length);
    return times.copyWith(
      start: video.start + _later(times.start, Duration.zero),
      end: video.start + _earlier(times.end, video.length),
    );
  }

  /// Joins the part with every part that it overlaps.
  static void _add(List<TimeRange> parts, TimeRange added) {
    final overlapped = [
      for (final part in parts)
        if (part.start < added.end && added.start < part.end) part,
    ];
    if (overlapped.isEmpty) return parts.add(added);
    final place = parts.indexOf(overlapped.first);
    parts.removeWhere(overlapped.contains);
    final joined = overlapped.fold(
      overlapped.first,
      (joined, part) => joined.copyWith(
        start: _earlier(joined.start, part.start),
        end: _later(joined.end, part.end),
      ),
    );
    parts.insert(
      place,
      joined.copyWith(
        start: _earlier(joined.start, added.start),
        end: _later(joined.end, added.end),
      ),
    );
  }

  Timeline removePart(TimeRange removed) {
    _check(removed, videoLength);
    return keepParts([
      for (final part in parts)
        for (final rest in [
          part.copyWith(end: _earlier(part.end, removed.start)),
          part.copyWith(
            start: _later(part.start, removed.end),
            transition: removed.start > part.start
                ? PartTransition.none
                : part.transition,
          ),
        ])
          if (rest.length >= minLength) rest,
    ]);
  }

  bool canSplitAt(Duration keptTime) {
    final (:index, :position) = locate(keptTime);
    final part = parts[index];
    return position - part.start >= minLength &&
        part.end - position >= minLength;
  }

  Timeline splitAt(Duration keptTime) {
    if (!canSplitAt(keptTime)) {
      throw const InvalidEditException('A part would be too short.');
    }
    final (:index, :position) = locate(keptTime);
    final part = parts[index];
    return keepParts([
      ...parts.take(index),
      part.copyWith(end: position),
      part.copyWith(start: position, transition: PartTransition.none),
      ...parts.skip(index + 1),
    ]);
  }

  Timeline movePart(int from, int to) {
    final moved = [...parts];
    moved.insert(to, moved.removeAt(from));
    return keepParts(moved);
  }

  Timeline withStart(Duration newStart, {int index = 0}) {
    final part = parts[index];
    final earliest = parts
        .where((other) => other.end <= part.start)
        .fold(
          videoOf(part).start,
          (latest, other) => _later(latest, other.end),
        );
    return replacePart(
      index,
      part.copyWith(start: _clamp(newStart, earliest, part.end - minLength)),
    );
  }

  Timeline withEnd(Duration newEnd, {int? index}) {
    final partIndex = index ?? parts.length - 1;
    final part = parts[partIndex];
    final latest = parts
        .where((other) => other.start >= part.end)
        .fold(
          videoOf(part).end,
          (first, other) => _earlier(first, other.start),
        );
    return replacePart(
      partIndex,
      part.copyWith(end: _clamp(newEnd, part.start + minLength, latest)),
    );
  }

  Timeline replacePart(int index, TimeRange part) =>
      keepParts([...parts]..[index] = part);

  /// The part that plays at this moment, and where that is in the original
  /// videos.
  ({int index, Duration position}) locate(Duration keptTime) {
    var left = _later(keptTime, Duration.zero);
    for (final (index, part) in parts.indexed) {
      if (left < part.length) {
        return (index: index, position: part.start + left);
      }
      left -= part.length;
    }
    return (index: parts.length - 1, position: end);
  }

  Duration positionOf(Duration keptTime) => locate(keptTime).position;

  Duration startOf(int index) => parts
      .take(index)
      .fold(Duration.zero, (total, part) => total + part.length);

  Duration keptTimeIn(int index, Duration position) {
    final part = parts[index];
    return startOf(index) +
        _clamp(position - part.start, Duration.zero, part.length);
  }

  /// Nothing if this moment of the original video was removed.
  Duration? keptTimeOf(Duration position) {
    final index = parts.indexWhere(
      (part) => position >= part.start && position < part.end,
    );
    return index < 0 ? null : keptTimeIn(index, position);
  }

  /// How strong a transition covers the picture, from 0 to 1.
  ({PartTransition transition, double amount}) coverAt(Duration keptTime) {
    final (:index, :position) = locate(keptTime);
    final part = parts[index];
    final fromStart = position - part.start;
    final toEnd = part.end - position;
    final isStart = fromStart < toEnd;
    final transition = transitionBefore(isStart ? index : index + 1);
    final distance = isStart ? fromStart : toEnd;
    final half = TimeRangeConstants.transitionHalf.inMicroseconds;
    return (
      transition: transition,
      amount: transition == PartTransition.none
          ? 0
          : (1 - distance.inMicroseconds / half).clamp(0, 1),
    );
  }

  /// Nothing comes before the first part or after the last one.
  PartTransition transitionBefore(int index) =>
      index == 0 || index == parts.length
      ? PartTransition.none
      : parts[index].transition;

  TimeRange _fit(TimeRange part) {
    _check(part, videoLength);
    final video = videoOf(part);
    final start = _clamp(part.start, video.start, video.end - minLength);
    return part.copyWith(
      start: start,
      end: _clamp(part.end, start + minLength, video.end),
    );
  }

  static void _check(TimeRange part, Duration length) {
    if (part.end <= part.start) {
      throw const InvalidEditException('A part must end after it starts.');
    }
    if (part.start >= length || part.end <= Duration.zero) {
      throw const InvalidEditException('A part is outside the video.');
    }
  }

  @override
  bool operator ==(Object other) =>
      other is Timeline &&
      listEquals(other.videos, videos) &&
      other.minLength == minLength &&
      listEquals(other.parts, parts);

  @override
  int get hashCode =>
      Object.hash(Object.hashAll(videos), minLength, Object.hashAll(parts));

  static Duration _earlier(Duration a, Duration b) => a < b ? a : b;

  static Duration _later(Duration a, Duration b) => a > b ? a : b;

  static Duration _clamp(Duration value, Duration lowest, Duration highest) =>
      _earlier(_later(value, lowest), highest);
}
