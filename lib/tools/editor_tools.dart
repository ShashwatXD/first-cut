import '../models/models.dart';
import 'editor_tool.dart';
import 'editor_tool_constants.dart';

final List<EditorTool> editorTools = [
  EditorTool(
    name: EditorToolConstants.keepParts,
    description: EditorToolConstants.keepPartsDescription,
    parameters: EditorToolConstants.timeRangesSchema,
    run: (edit, arguments) {
      final parts = arguments[EditorToolConstants.parts] as List;
      if (parts.length > EditorToolConstants.maxParts) {
        throw const InvalidEditException('There are too many parts.');
      }
      final timeline = edit.timeline.keepParts([
        for (final part in parts)
          TimeRange.fromJson(part as Map<String, dynamic>),
      ]);
      return edit.copyWith(timeline: timeline);
    },
  ),
  EditorTool(
    name: EditorToolConstants.removePart,
    description: EditorToolConstants.removePartDescription,
    parameters: EditorToolConstants.timeRangeSchema,
    run: (edit, arguments) => edit.copyWith(
      timeline: edit.timeline.removePart(TimeRange.fromJson(arguments)),
    ),
  ),
  EditorTool(
    name: EditorToolConstants.setResolution,
    description: EditorToolConstants.setResolutionDescription,
    parameters: EditorToolConstants.resolutionSchema,
    run: (edit, arguments) {
      final resolution = OutputResolution.fromLabel(
        arguments[EditorToolConstants.resolution],
      );
      if (resolution == null) {
        throw const InvalidEditException('That resolution is not available.');
      }
      return edit.copyWith(resolution: resolution);
    },
  ),
];
