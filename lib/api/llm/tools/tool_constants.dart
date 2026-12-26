import '../../../models/models.dart';
import '../../../models/time_range_constants.dart';

abstract final class ToolConstants {
  static const maxCalls = 20;
  static const maxParts = 50;

  static const keepParts = 'keep_parts';
  static const keepPartsDescription =
      'Keeps only the given parts of the videos and removes everything else. '
      'It replaces what is kept now. Call it once, with every part to keep. '
      'They play in the order of the list. Two parts that touch make a split.';

  static const removePart = 'remove_part';
  static const removePartDescription =
      'Removes one part of a video and closes the gap. Call it once for '
      'each part to remove.';

  static const explainEdit = 'explain_edit';
  static const explainEditDescription =
      'Tells the user about the edit. Call it once, together with the edit.';
  static const maxReasonLength = 160;
  static const maxSuggestions = 2;
  static const maxSuggestionLength = 40;

  static const reason = 'reason';
  static const suggestions = 'suggestions';
  static const explanationSchema = {
    'type': 'object',
    'properties': {
      reason: {
        'type': 'string',
        'description':
            'One short sentence: what is visible in the kept parts and why '
            'it fits the request. At most 20 words.',
      },
      suggestions: {
        'type': 'array',
        'items': {'type': 'string'},
        'maxItems': maxSuggestions,
        'description':
            'Two different next requests about this video, each at most 5 '
            'words, that keep or remove a visible part.',
      },
    },
    'required': [reason, suggestions],
  };

  static const reply = 'reply';
  static const replyDescription =
      'Answers the user without changing the video. Use it alone, for a '
      'question, or to say why an edit is not possible.';
  static const maxReplyLength = 300;
  static const text = 'text';
  static const replySchema = {
    'type': 'object',
    'properties': {
      text: {
        'type': 'string',
        'description': 'The answer, in at most 40 words.',
      },
    },
    'required': [text],
  };

  static const parts = 'parts';

  static const video = 'video';
  static const _videoSchema = {
    'type': 'integer',
    'description': 'The number of the video that the part is from.',
  };

  static const timeRangeSchema = {
    'type': 'object',
    'properties': {
      video: _videoSchema,
      TimeRangeConstants.startSeconds: {'type': 'number'},
      TimeRangeConstants.endSeconds: {'type': 'number'},
    },
    'required': [
      video,
      TimeRangeConstants.startSeconds,
      TimeRangeConstants.endSeconds,
    ],
  };
  static final partSchema = {
    'type': 'object',
    'properties': {
      video: _videoSchema,
      TimeRangeConstants.startSeconds: {'type': 'number'},
      TimeRangeConstants.endSeconds: {'type': 'number'},
      TimeRangeConstants.transition: {
        'type': 'string',
        'enum': [for (final transition in PartTransition.values) transition.id],
        'description':
            'How this part follows the part before it. It has no effect on '
            'the first part.',
      },
      TimeRangeConstants.effect: {
        'type': 'string',
        'enum': [for (final effect in PartEffect.values) effect.id],
        'description': 'The look of the colours in this part.',
      },
    },
    'required': [
      video,
      TimeRangeConstants.startSeconds,
      TimeRangeConstants.endSeconds,
    ],
  };
  static final timeRangesSchema = {
    'type': 'object',
    'properties': {
      parts: {'type': 'array', 'items': partSchema, 'maxItems': maxParts},
    },
    'required': [parts],
  };
}
