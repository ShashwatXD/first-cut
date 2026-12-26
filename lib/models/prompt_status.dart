import 'package:flutter/foundation.dart';

import 'edit_answer.dart';

enum PromptPhase { idle, uploading, finding, fixing, done, failed }

@immutable
class PromptStatus {
  const PromptStatus({
    this.phase = PromptPhase.idle,
    this.uploadProgress = 0,
    this.pendingTokens = 0,
    this.answer,
    this.error,
  });

  final PromptPhase phase;

  /// From 0 to 1.
  final double uploadProgress;

  /// An estimate, because Gemini reports the real count only with its answer.
  final int pendingTokens;
  final EditAnswer? answer;
  final Object? error;

  bool get isWorking => switch (phase) {
    PromptPhase.uploading || PromptPhase.finding || PromptPhase.fixing => true,
    PromptPhase.idle || PromptPhase.done || PromptPhase.failed => false,
  };

  PromptStatus copyWith({
    PromptPhase? phase,
    double? uploadProgress,
    int? pendingTokens,
    EditAnswer? answer,
    Object? error,
  }) => PromptStatus(
    phase: phase ?? this.phase,
    uploadProgress: uploadProgress ?? this.uploadProgress,
    pendingTokens: pendingTokens ?? this.pendingTokens,
    answer: answer ?? this.answer,
    error: error ?? this.error,
  );
}
