import 'package:flutter/foundation.dart';

import 'time_range_constants.dart';

/// Times always count from the start of the original video.
@immutable
class TimeRange {
  const TimeRange({required this.start, required this.end});

  TimeRange.fromJson(Map<String, dynamic> json)
    : start = _fromSeconds(json[TimeRangeConstants.startSeconds] as num),
      end = _fromSeconds(json[TimeRangeConstants.endSeconds] as num);

  Map<String, Object> toJson() => {
    TimeRangeConstants.startSeconds: start.inMilliseconds / 1000,
    TimeRangeConstants.endSeconds: end.inMilliseconds / 1000,
  };

  final Duration start;
  final Duration end;

  Duration get length => end - start;

  @override
  bool operator ==(Object other) =>
      other is TimeRange && other.start == start && other.end == end;

  @override
  int get hashCode => Object.hash(start, end);

  @override
  String toString() => 'TimeRange($start to $end)';

  static Duration _fromSeconds(num seconds) {
    if (!seconds.isFinite || seconds.abs() > TimeRangeConstants.maxSeconds) {
      throw FormatException('Not a time in a video', seconds);
    }
    return Duration(milliseconds: (seconds * 1000).round());
  }
}
