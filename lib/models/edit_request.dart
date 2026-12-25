import 'time_range.dart';
import 'timed_frame.dart';

class EditRequest {
  const EditRequest({
    required this.prompt,
    required this.videoLength,
    required this.keptParts,
    required this.frames,
  });

  final String prompt;
  final Duration videoLength;
  final List<TimeRange> keptParts;
  final List<TimedFrame> frames;

  Map<String, Object> toJson() => {
    'type': 'user_input',
    'content': [
      _text('Video length: ${_seconds(videoLength)}'),
      for (final frame in frames) ...[
        _text('Frame at ${_seconds(frame.time)}'),
        frame.toJson(),
      ],
      for (final part in keptParts)
        _text('Kept now: ${_seconds(part.start)} to ${_seconds(part.end)}'),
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
