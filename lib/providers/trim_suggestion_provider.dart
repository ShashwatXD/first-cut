import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../api/api_exception.dart';
import '../models/models.dart';
import '../tools/editor_tools.dart';
import '../tools/explain_edit_tool.dart';
import '../tools/tool_handler.dart';
import 'ai_access.dart';
import 'api_provider.dart';
import 'chats_provider.dart';
import 'editor_constants.dart';
import 'editor_provider.dart';
import 'timeline_frames_provider.dart';
import 'tokens_used_provider.dart';

final trimSuggestionProvider = NotifierProvider.autoDispose
    .family<TrimSuggestionController, PromptStatus, String>(
      TrimSuggestionController.new,
    );

class TrimSuggestionController extends Notifier<PromptStatus> {
  TrimSuggestionController(this.videoPath);

  final String videoPath;

  List<TimedFrame>? _frames;
  Completer<void>? _run;

  @override
  PromptStatus build() {
    ref.onDispose(_stopRun);
    return const PromptStatus();
  }

  Future<void> suggest(String prompt) async {
    if (state.isWorking) return;
    final run = _run = Completer<void>();
    state = const PromptStatus(phase: PromptPhase.reading);
    try {
      await _suggest(prompt, run);
      if (!_isActive(run)) return;
      state = state.copyWith(phase: PromptPhase.done, pendingTokens: 0);
    } on Object catch (error) {
      if (!_isActive(run)) return;
      state = state.copyWith(
        phase: PromptPhase.failed,
        pendingTokens: 0,
        error: error,
      );
    }
  }

  void cancel() {
    if (!state.isWorking) return;
    _stopRun();
    state = const PromptStatus();
  }

  Future<void> _suggest(String prompt, Completer<void> run) async {
    final editorProvider = editorControllerProvider(videoPath);
    final llmRepo = ref.read(llmRepoProvider);
    final tokensUsed = ref.read(tokensUsedTodayProvider.notifier);

    final apiKey = await ref.readAiKey();
    if (!_isActive(run)) return;

    final edit = (await ref.read(editorProvider.future)).edit;
    if (!_isActive(run)) return;
    final frames = _frames ?? await _readFrames(edit.timeline.videoLength, run);
    if (!_isActive(run)) return;
    if (frames.isEmpty) throw const UnreadableFootageException();
    _frames = frames;

    final request = EditRequest(prompt: prompt, edit: edit, frames: frames);
    ref.checkAiLimit(request.estimatedTokens);

    state = state.copyWith(
      phase: PromptPhase.finding,
      totalFrames: frames.length,
      pendingTokens: request.estimatedTokens,
    );
    final handler = ToolHandler(editorTools);
    final answer = await llmRepo.requestEdit(
      apiKey: apiKey,
      request: request,
      tools: [
        for (final tool in handler.tools) tool.toJson(),
        ExplainEditTool.json,
      ],
      runTools: (calls) => _runTools(handler, edit, calls),
      onUsage: (usage) {
        tokensUsed.add(usage.total);
        if (ref.mounted) state = state.copyWith(pendingTokens: 0);
      },
      onRetry: () {
        if (!_isActive(run)) return;
        state = state.copyWith(
          phase: PromptPhase.fixing,
          pendingTokens: request.estimatedTokens,
        );
      },
      cancelled: run.future,
    );
    if (!_isActive(run)) return;
    ref.read(editorProvider.notifier).apply(answer.edit);
    state = state.copyWith(answer: answer);
    ref
        .read(chatsProvider.notifier)
        .addPrompt(
          videoPath,
          request.prompt,
          ref.read(editorProvider).requireValue.edit,
        );
  }

  EditAnswer _runTools(
    ToolHandler handler,
    VideoEdit edit,
    List<ToolCall> calls,
  ) {
    final edits = [
      for (final call in calls)
        if (!ExplainEditTool.isCalledBy(call)) call,
    ];
    if (edits.isEmpty) throw const ApiException(ApiFailure.noMatch);
    return ExplainEditTool.answer(
      handler.run(edit, edits),
      calls.where(ExplainEditTool.isCalledBy),
    );
  }

  Future<List<TimedFrame>> _readFrames(
    Duration videoLength,
    Completer<void> run,
  ) async {
    final times = frameTimes(videoLength, aiFrameCount(videoLength));
    final frames = <TimedFrame>[];
    for (final (index, time) in times.indexed) {
      if (!_isActive(run)) break;
      state = state.copyWith(
        readFrames: index,
        totalFrames: times.length,
        pendingTokens: frames.length * EditRequestConstants.tokensPerFrame,
      );
      final jpeg = await readFrame(videoPath, time);
      if (jpeg != null) frames.add(TimedFrame(time: time, jpeg: jpeg));
    }
    return frames;
  }

  bool _isActive(Completer<void> run) => ref.mounted && !run.isCompleted;

  void _stopRun() {
    final run = _run;
    if (run != null && !run.isCompleted) run.complete();
  }
}

class UnreadableFootageException implements Exception {
  const UnreadableFootageException();
}

int aiFrameCount(Duration videoLength) =>
    (videoLength.inMilliseconds /
            EditorConstants.aiFrameInterval.inMilliseconds)
        .ceil()
        .clamp(1, EditorConstants.aiFrameLimit);
