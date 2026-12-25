import '../../providers/providers.dart';

/// Gemini sees a few still frames, hears nothing, and returns one continuous
/// part. So every prompt names what is visible and where the part ends.
abstract final class WelcomeConstants {
  static const Map<VideoKind, String> promptByKind = {
    VideoKind.montage:
        'Keep the part with the most movement, where the scene changes the '
        'most between frames.',
    VideoKind.vlog:
        'Keep the part where the place is shown in a wide shot, with the view '
        'filling the frame.',
    VideoKind.talkingHead:
        'Keep the part where one person faces the camera, without the setup '
        'at the start and end.',
    VideoKind.explainer:
        'Keep the part where the screen, board or diagram being explained is '
        'clearly visible.',
    VideoKind.productDemo:
        'Keep the part where hands are using the product, from the first '
        'touch to the result.',
    VideoKind.podcastClips:
        'Keep the part where the people are smiling or laughing at the table.',
    VideoKind.promo:
        'Keep the part where the product is in close-up and fills most of the '
        'frame.',
    VideoKind.launchVideo:
        'Keep the reveal, from just before the product appears until it is '
        'fully visible.',
  };
}
