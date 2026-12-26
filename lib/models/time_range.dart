import 'package:flutter/foundation.dart';

import 'part_effect.dart';
import 'part_transition.dart';
import 'time_range_constants.dart';

/// Times always count in the original videos, never in the finished cut. See
/// `SourceVideo` for how several videos share one line of time.
@immutable
class TimeRange {
  const TimeRange({
    required this.start,
    required this.end,
    this.transition = PartTransition.none,
    this.effect = PartEffect.none,
  });

  TimeRange.fromJson(Map<String, dynamic> json)
    : start = _fromSeconds(json[TimeRangeConstants.startSeconds] as num),
      end = _fromSeconds(json[TimeRangeConstants.endSeconds] as num),
      transition = PartTransition.fromId(json[TimeRangeConstants.transition]),
      effect = PartEffect.fromId(json[TimeRangeConstants.effect]);

  Map<String, Object> toJson() => {
    TimeRangeConstants.startSeconds: start.inMilliseconds / 1000,
    TimeRangeConstants.endSeconds: end.inMilliseconds / 1000,
    if (transition != PartTransition.none)
      TimeRangeConstants.transition: transition.id,
    if (effect != PartEffect.none) TimeRangeConstants.effect: effect.id,
  };

  final Duration start;
  final Duration end;
  final PartTransition transition;
  final PartEffect effect;

  Duration get length => end - start;

  TimeRange copyWith({
    Duration? start,
    Duration? end,
    PartTransition? transition,
    PartEffect? effect,
  }) => TimeRange(
    start: start ?? this.start,
    end: end ?? this.end,
    transition: transition ?? this.transition,
    effect: effect ?? this.effect,
  );

  @override
  bool operator ==(Object other) =>
      other is TimeRange &&
      other.start == start &&
      other.end == end &&
      other.transition == transition &&
      other.effect == effect;

  @override
  int get hashCode => Object.hash(start, end, transition, effect);

  @override
  String toString() =>
      'TimeRange($start to $end, ${transition.id}, ${effect.id})';

  static Duration _fromSeconds(num seconds) {
    if (!seconds.isFinite || seconds.abs() > TimeRangeConstants.maxSeconds) {
      throw FormatException('Not a time in a video', seconds);
    }
    return Duration(milliseconds: (seconds * 1000).round());
  }
}
