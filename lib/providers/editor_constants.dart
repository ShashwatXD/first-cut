abstract final class EditorConstants {
  static const maxVideos = 5;
  static const seekTolerance = Duration(milliseconds: 300);

  /// A position this far after a part is an old one, from before a seek.
  static const maxOvershoot = Duration(seconds: 1);

  /// How much is played before a cut, to show its transition.
  static const beforeCut = Duration(seconds: 1);
  static const frameMaxHeight = 200;
  static const frameQuality = 70;

  static const thumbnailFrameLimit = 12;
  static const thumbnailMaxHeight = 1080;
  static const thumbnailQuality = 90;
}
