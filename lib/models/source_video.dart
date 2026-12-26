import 'package:flutter/foundation.dart';

/// One video of the project. The videos lie one after the other on a single
/// line of time, and [start] is where this one begins on it.
@immutable
class SourceVideo {
  const SourceVideo({
    required this.path,
    required this.start,
    required this.length,
  });

  final String path;
  final Duration start;
  final Duration length;

  Duration get end => start + length;

  @override
  bool operator ==(Object other) =>
      other is SourceVideo &&
      other.path == path &&
      other.start == start &&
      other.length == length;

  @override
  int get hashCode => Object.hash(path, start, length);
}
