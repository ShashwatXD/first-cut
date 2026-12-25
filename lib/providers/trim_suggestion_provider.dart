import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../api/api_exception.dart';
import '../models/models.dart';
import '../tools/editor_tools.dart';
import '../tools/tool_handler.dart';
import 'api_provider.dart';
import 'editor_constants.dart';
import 'editor_provider.dart';
import 'gemini_key_provider.dart';
import 'timeline_frames_provider.dart';

final trimSuggestionProvider = NotifierProvider.autoDispose
    .family<TrimSuggestionController, AsyncValue<void>, String>(
      TrimSuggestionController.new,
    );

class TrimSuggestionController extends Notifier<AsyncValue<void>> {
  TrimSuggestionController(this.videoPath);

  final String videoPath;

  List<TimedFrame>? _frames;

  @override
  AsyncValue<void> build() => const AsyncData(null);

  Future<void> suggest(String prompt) async {
    if (state.isLoading) return;
    state = const AsyncLoading();
    final result = await AsyncValue.guard(() => _suggest(prompt));
    if (ref.mounted) state = result;
  }

  Future<void> _suggest(String prompt) async {
    final editor = ref.read(editorControllerProvider(videoPath).notifier);
    final timeline = ref
        .read(editorControllerProvider(videoPath))
        .requireValue
        .timeline;
    final llmRepo = ref.read(llmRepoProvider);

    final apiKey = await ref.read(geminiKeyProvider.future);
    if (apiKey == null) throw const ApiException(ApiFailure.missingKey);

    final frames = _frames ?? await _readFrames(timeline.videoLength);
    if (!ref.mounted) return;
    if (frames.isEmpty) throw const ApiException(ApiFailure.badResponse);
    _frames = frames;

    final handler = ToolHandler(editorTools);
    final edited = await llmRepo.requestEdit(
      apiKey: apiKey,
      request: EditRequest(
        prompt: prompt,
        videoLength: timeline.videoLength,
        keptParts: timeline.parts,
        frames: frames,
      ),
      tools: [for (final tool in handler.tools) tool.toJson()],
      runTools: (calls) => handler.run(timeline, calls),
    );
    if (ref.mounted) editor.apply(edited);
  }

  Future<List<TimedFrame>> _readFrames(Duration videoLength) async {
    final frames = <TimedFrame>[];
    for (final time in frameTimes(videoLength, aiFrameCount(videoLength))) {
      if (!ref.mounted) break;
      final jpeg = await readFrame(videoPath, time);
      if (jpeg != null) frames.add(TimedFrame(time: time, jpeg: jpeg));
    }
    return frames;
  }
}

int aiFrameCount(Duration videoLength) =>
    (videoLength.inMilliseconds /
            EditorConstants.aiFrameInterval.inMilliseconds)
        .ceil()
        .clamp(1, EditorConstants.aiFrameLimit);
