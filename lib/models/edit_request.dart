import 'dart:convert';

import 'chat_turn.dart';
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
    this.history = '',
    this.selectedPart,
    this.playhead,
    this.isLastEditUndone = false,
  }) : prompt = cleanText(prompt, EditRequestConstants.maxPromptLength);

  final String prompt;
  final VideoEdit edit;

  /// In the order of the videos in the timeline.
  final List<UploadedVideo> videos;

  /// From [describeHistory].
  final String history;

  /// The part that the user tapped before writing the prompt.
  final TimeRange? selectedPart;

  /// Where the user was in the cut when they sent the prompt.
  final Duration? playhead;
  final bool isLastEditUndone;

  /// Known before the upload, so a video over the limit is never sent.
  static int estimateTokens(String text, Duration videoLength) =>
      videoLength.inSeconds * EditRequestConstants.tokensPerVideoSecond +
      text.length ~/ EditRequestConstants.charactersPerToken;

  /// The newest turns that fit the limit, as text. The steps of Gemini itself
  /// cannot be sent again without its signatures, and those are not saved.
  static String describeHistory(List<ChatTurn> turns) {
    const maxLength =
        EditRequestConstants.maxHistoryTokens *
        EditRequestConstants.charactersPerToken;
    final described = <String>[];
    var length = 0;
    for (final turn in turns.reversed.take(
      EditRequestConstants.maxHistoryTurns,
    )) {
      final text = [
        'User: ${turn.prompt}',
        for (final call in turn.calls)
          'You called ${call.name} ${jsonEncode(call.arguments)}',
        if (turn.reply.isNotEmpty) 'You said: ${turn.reply}',
      ].join('\n');
      length += text.length;
      if (length > maxLength) break;
      described.add(text);
    }
    return described.reversed.join('\n');
  }

  // The videos come first and stay the same, so Gemini can reuse its work.
  Map<String, Object> toJson() => {
    'type': 'user_input',
    'content': [
      for (final (index, video) in edit.timeline.videos.indexed) ...[
        _text('Video ${index + 1}, length ${_seconds(video.length)}'),
        videos[index].toJson(),
      ],
      if (history.isNotEmpty)
        _text('Earlier in this chat, oldest first:\n$history'),
      _text(_describeCut()),
      _text('Request: $prompt'),
    ],
  };

  /// What the user sees on the screen. A line without news is left out.
  String _describeCut() {
    final timeline = edit.timeline;
    final selected = timeline.parts.indexWhere((part) => part == selectedPart);
    return [
      if (isLastEditUndone) 'The user undid your last edit.',
      'The cut now:',
      for (var index = 0; index < timeline.parts.length; index++)
        _describeClip(timeline, index),
      if (selected >= 0) 'Selected: clip ${selected + 1}',
      if (playhead case final playhead?) _describePlayhead(timeline, playhead),
    ].join('\n');
  }

  static String _describePlayhead(Timeline timeline, Duration playhead) {
    final (:index, :position) = timeline.locate(playhead);
    final video = timeline.videoOf(timeline.parts[index]);
    return 'Playhead: ${_seconds(playhead)} in the cut = '
        'video ${timeline.videos.indexOf(video) + 1} at '
        '${_seconds(position - video.start)}';
  }

  /// Like "Clip 2: 5.00s to 8.00s in the cut = video 1, 20.00s to 23.00s".
  static String _describeClip(Timeline timeline, int index) {
    final part = timeline.parts[index];
    final video = timeline.videoOf(part);
    final start = timeline.startOf(index);
    return [
      'Clip ${index + 1}: ${_seconds(start)} to '
          '${_seconds(start + part.length)} in the cut = '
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
