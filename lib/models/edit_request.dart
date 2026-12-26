import 'clean_text.dart';
import 'edit_request_constants.dart';
import 'part_effect.dart';
import 'part_transition.dart';
import 'time_range.dart';
import 'timeline.dart';
import 'uploaded_video.dart';
import 'video_edit.dart';

class EditRequest {
  EditRequest({
    required String prompt,
    required this.edit,
    required this.videos,
    this.selectedPart,
  }) : prompt = cleanText(prompt, EditRequestConstants.maxPromptLength);

  final String prompt;
  final VideoEdit edit;

  /// In the order of the videos in the timeline.
  final List<UploadedVideo> videos;

  /// The part that the user tapped before writing the prompt.
  final TimeRange? selectedPart;

  /// Known before the upload, so a video over the limit is never sent.
  static int estimateTokens(String prompt, Duration videoLength) =>
      videoLength.inSeconds * EditRequestConstants.tokensPerVideoSecond +
      prompt.length ~/ EditRequestConstants.charactersPerToken;

  Map<String, Object> toJson() => {
    'type': 'user_input',
    'content': [
      for (final (index, video) in edit.timeline.videos.indexed) ...[
        _text('Video ${index + 1}, length ${_seconds(video.length)}'),
        videos[index].toJson(),
      ],
      for (final part in edit.timeline.parts)
        _text('Kept now: ${_describe(edit.timeline, part)}'),
      if (selectedPart case final part?)
        _text('Selected by the user: ${_describe(edit.timeline, part)}'),
      _text('Request: $prompt'),
    ],
  };

  static String _describe(Timeline timeline, TimeRange part) {
    final video = timeline.videoOf(part);
    return [
      'video ${timeline.videos.indexOf(video) + 1}',
      '${_seconds(part.start - video.start)} to '
          '${_seconds(part.end - video.start)}',
      if (part.transition != PartTransition.none)
        'transition ${part.transition.id}',
      if (part.effect != PartEffect.none) 'effect ${part.effect.id}',
    ].join(', ');
  }

  static Map<String, Object> _text(String text) => {
    'type': 'text',
    'text': text,
  };

  static String _seconds(Duration duration) =>
      '${(duration.inMilliseconds / 1000).toStringAsFixed(2)}s';
}
