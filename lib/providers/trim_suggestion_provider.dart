import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../api/api_exception.dart';
import '../api/llm/llm_repo.dart';
import '../models/models.dart';
import '../tools/editor_tools.dart';
import '../tools/explain_edit_tool.dart';
import '../tools/reply_tool.dart';
import '../tools/tool_handler.dart';
import 'ai_access.dart';
import 'api_provider.dart';
import 'chats_provider.dart';
import 'editor_provider.dart';
import 'tokens_used_provider.dart';

final trimSuggestionProvider = NotifierProvider.autoDispose
    .family<TrimSuggestionController, PromptStatus, String>(
      TrimSuggestionController.new,
    );

class TrimSuggestionController extends Notifier<PromptStatus> {
  TrimSuggestionController(this.videoPath);

  final String videoPath;

  /// By the path of the video on the phone.
  final Map<String, UploadedVideo> _uploaded = {};
  Completer<void>? _run;

  /// The last edit of the AI, and its place in the undo history.
  ({VideoEdit edit, int step})? _lastAiEdit;

  @override
  PromptStatus build() {
    ref.onDispose(_stopRun);
    return const PromptStatus();
  }

  Future<void> suggest(String prompt, {TimeRange? selectedPart}) async {
    if (state.isWorking) return;
    final run = _run = Completer<void>();
    state = const PromptStatus(phase: PromptPhase.uploading);
    try {
      await _suggest(prompt, selectedPart, run);
      if (!_isActive(run)) return;
      state = state.copyWith(phase: PromptPhase.done, pendingTokens: 0);
    } on Object catch (error) {
      if (!_isActive(run)) return;
      // The key or the uploaded video can be gone, so send it again next time.
      if (error case ApiException(
        failure: ApiFailure.unauthorized || ApiFailure.unavailable,
      )) {
        _uploaded.clear();
      }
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

  Future<void> _suggest(
    String prompt,
    TimeRange? selectedPart,
    Completer<void> run,
  ) async {
    final editorProvider = editorControllerProvider(videoPath);
    final llmRepo = ref.read(llmRepoProvider);
    final tokensUsed = ref.read(tokensUsedTodayProvider.notifier);
    // Read before the upload, because the video can play on.
    final playhead = ref.read(editorProvider).value?.playhead.value;

    final apiKey = await ref.readAiKey();
    if (!_isActive(run)) return;

    final editor = await ref.read(editorProvider.future);
    final edit = editor.edit;
    if (!_isActive(run)) return;
    final chats = ref.read(chatsProvider.notifier);
    final history = EditRequest.describeHistory(
      chats.find(videoPath)?.turns ?? const [],
    );
    final estimatedTokens = EditRequest.estimateTokens(
      '$history$prompt',
      edit.timeline.videoLength,
    );
    ref.checkAiLimit(estimatedTokens);

    final paths = {for (final video in edit.timeline.videos) video.path};
    final missing = paths.difference(_uploaded.keys.toSet());
    for (final (index, path) in missing.indexed) {
      final video = await _upload(
        path,
        llmRepo,
        apiKey,
        run,
        onProgress: (progress) => state = state.copyWith(
          uploadProgress: (index + progress) / missing.length,
        ),
      );
      if (!_isActive(run)) return;
      _uploaded[path] = video;
    }

    final request = EditRequest(
      prompt: prompt,
      edit: edit,
      videos: [
        for (final video in edit.timeline.videos) _uploaded[video.path]!,
      ],
      selectedPart: selectedPart,
      history: history,
      playhead: playhead,
      isLastEditUndone: _isLastEditUndone(editor),
    );
    state = state.copyWith(
      phase: PromptPhase.finding,
      pendingTokens: estimatedTokens,
    );
    final handler = ToolHandler(editorTools);
    final answer = await llmRepo.requestEdit(
      apiKey: apiKey,
      request: request,
      tools: aiTools,
      runTools: (calls) => _runTools(handler, edit, calls),
      onUsage: (usage) {
        tokensUsed.add(usage.total);
        if (ref.mounted) state = state.copyWith(pendingTokens: 0);
      },
      onRetry: () {
        if (!_isActive(run)) return;
        state = state.copyWith(
          phase: PromptPhase.fixing,
          pendingTokens: estimatedTokens,
        );
      },
      cancelled: run.future,
    );
    if (!_isActive(run)) return;
    if (!answer.isReply) {
      ref.read(editorProvider.notifier).apply(answer.edit);
      final step = ref.read(editorProvider).requireValue.undoSteps.length;
      _lastAiEdit = (edit: answer.edit, step: step);
    }
    state = state.copyWith(answer: answer);
    final timeline = answer.edit.timeline;
    chats.addTurn(
      videoPath,
      ChatTurn(
        prompt: request.prompt,
        reply: answer.reason,
        calls: answer.calls,
        clipCount: timeline.parts.length,
        length: timeline.length,
      ),
      ref.read(editorProvider).requireValue.edit,
    );
  }

  bool _isLastEditUndone(EditorState editor) {
    final last = _lastAiEdit;
    if (last == null) return false;
    final steps = [...editor.undoSteps, editor.edit];
    return last.step >= steps.length || steps[last.step] != last.edit;
  }

  EditAnswer _runTools(
    ToolHandler handler,
    VideoEdit edit,
    List<ToolCall> calls,
  ) {
    final edits = [
      for (final call in calls)
        if (!ExplainEditTool.isCalledBy(call) && !ReplyTool.isCalledBy(call))
          call,
    ];
    if (edits.isEmpty) {
      final reply = ReplyTool.read(calls.where(ReplyTool.isCalledBy));
      if (reply.isEmpty) throw const ApiException(ApiFailure.noMatch);
      return EditAnswer(edit: edit, reason: reply);
    }
    return ExplainEditTool.answer(
      handler.run(edit, edits),
      edits,
      calls.where(ExplainEditTool.isCalledBy),
    );
  }

  Future<UploadedVideo> _upload(
    String path,
    LlmRepo llmRepo,
    String apiKey,
    Completer<void> run, {
    required void Function(double progress) onProgress,
  }) async {
    final file = File(path);
    if (!await file.exists()) throw const UnreadableFootageException();
    return llmRepo.uploadVideo(
      apiKey: apiKey,
      file: file,
      onProgress: (progress) {
        if (_isActive(run)) onProgress(progress);
      },
      cancelled: run.future,
    );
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
