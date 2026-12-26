abstract final class TimeRangeConstants {
  static const startSeconds = 'start_seconds';
  static const endSeconds = 'end_seconds';
  static const maxSeconds = 86400;
  static const transition = 'transition';
  static const effect = 'effect';

  /// A transition darkens the end of one part and the start of the next one.
  static const transitionHalf = Duration(milliseconds: 300);
}
