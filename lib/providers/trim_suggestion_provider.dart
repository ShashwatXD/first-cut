import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../api/api_exception.dart';
import '../api/llm/llm_repo.dart';
import '../config/app_config.dart';
import 'api_provider.dart';
import 'editor_provider.dart';
import 'gemini_key_provider.dart';
import 'timeline_frames_provider.dart';

/// Loading while Gemini works, then data once the trim is applied.
/// Closing the prompt disposes this, and a late answer is ignored.
final trimSuggestionProvider = NotifierProvider.autoDispose
    .family<TrimSuggestionController, AsyncValue<void>, String>(
      TrimSuggestionController.new,
    );

class TrimSuggestionController extends Notifier<AsyncValue<void>> {
  TrimSuggestionController(this.videoPath);

  final String videoPath;

  @override
  AsyncValue<void> build() => const AsyncData(null);

  Future<void> suggest(String request) async {
    if (state.isLoading) return;
    state = const AsyncLoading();
    final result = await AsyncValue.guard(() => _suggest(request));
    if (ref.mounted) state = result;
  }

  Future<void> _suggest(String request) async {
    final editor = ref.read(editorControllerProvider(videoPath).notifier);
    final videoLength = ref
        .read(editorControllerProvider(videoPath))
        .requireValue
        .trim
        .videoLength;
    final frames = _timedFrames(videoLength);
    final llmRepo = ref.read(llmRepoProvider);

    final apiKey = await ref.read(geminiKeyProvider.future);
    if (apiKey == null) throw const ApiException(ApiFailure.missingKey);

    final suggestion = await llmRepo.suggestTrim(
      apiKey: apiKey,
      request: request,
      videoLength: videoLength,
      frames: frames,
    );
    if (ref.mounted) editor.applyTrim(suggestion.start, suggestion.end);
  }

  List<TimedFrame> _timedFrames(Duration videoLength) {
    final frames =
        ref
            .read(
              timelineFramesProvider((
                videoPath: videoPath,
                videoLength: videoLength,
              )),
            )
            .value ??
        const [];
    final times = frameTimes(
      videoLength,
      AppConfig.instance.timelineFrameCount,
    );
    return [
      for (final (index, frame) in frames.indexed)
        if (frame != null) (time: times[index], jpeg: frame),
    ];
  }
}
