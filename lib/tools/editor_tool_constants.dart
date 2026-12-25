import '../models/output_resolution.dart';
import '../models/time_range_constants.dart';

abstract final class EditorToolConstants {
  static const maxCalls = 20;
  static const maxParts = 50;

  static const keepParts = 'keep_parts';
  static const keepPartsDescription =
      'Keeps only the given parts of the video and removes everything else. '
      'It replaces what is kept now. Call it once, with every part to keep.';

  static const removePart = 'remove_part';
  static const removePartDescription =
      'Removes one part of the video and closes the gap. Call it once for '
      'each part to remove.';

  static const setResolution = 'set_resolution';
  static const setResolutionDescription =
      'Sets the resolution of the output video. It does not change the cut. '
      'Call it only when the request asks for a resolution or a quality.';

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

  static const parts = 'parts';
  static const resolution = 'resolution';

  static const timeRangeSchema = {
    'type': 'object',
    'properties': {
      TimeRangeConstants.startSeconds: {'type': 'number'},
      TimeRangeConstants.endSeconds: {'type': 'number'},
    },
    'required': [
      TimeRangeConstants.startSeconds,
      TimeRangeConstants.endSeconds,
    ],
  };
  static final resolutionSchema = {
    'type': 'object',
    'properties': {
      resolution: {
        'type': 'string',
        'enum': [for (final value in OutputResolution.values) value.label],
      },
    },
    'required': [resolution],
  };
  static const timeRangesSchema = {
    'type': 'object',
    'properties': {
      parts: {'type': 'array', 'items': timeRangeSchema, 'maxItems': maxParts},
    },
    'required': [parts],
  };
}
