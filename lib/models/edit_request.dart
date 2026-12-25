import 'clean_text.dart';
import 'edit_request_constants.dart';
import 'timed_frame.dart';
import 'video_edit.dart';

class EditRequest {
  EditRequest({
    required String prompt,
    required this.edit,
    required this.frames,
  }) : prompt = cleanText(prompt, EditRequestConstants.maxPromptLength);

  final String prompt;
  final VideoEdit edit;
  final List<TimedFrame> frames;

  int get estimatedTokens =>
      frames.length * EditRequestConstants.tokensPerFrame +
      prompt.length ~/ EditRequestConstants.charactersPerToken;

  Map<String, Object> toJson() => {
    'type': 'user_input',
    'content': [
      _text('Video length: ${_seconds(edit.timeline.videoLength)}'),
      for (final frame in frames) ...[
        _text('Frame at ${_seconds(frame.time)}'),
        frame.toJson(),
      ],
      for (final part in edit.timeline.parts)
        _text('Kept now: ${_seconds(part.start)} to ${_seconds(part.end)}'),
      _text('Output resolution now: ${edit.resolution.label}'),
      _text('Request: $prompt'),
    ],
  };

  static Map<String, Object> _text(String text) => {
    'type': 'text',
    'text': text,
  };

  static String _seconds(Duration duration) =>
      '${(duration.inMilliseconds / 1000).toStringAsFixed(2)}s';
}
