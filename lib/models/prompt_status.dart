import 'package:flutter/foundation.dart';

import 'edit_answer.dart';

enum PromptPhase { idle, reading, finding, fixing, done, failed }

@immutable
class PromptStatus {
  const PromptStatus({
    this.phase = PromptPhase.idle,
    this.readFrames = 0,
    this.totalFrames = 0,
    this.pendingTokens = 0,
    this.answer,
    this.error,
  });

  final PromptPhase phase;
  final int readFrames;
  final int totalFrames;

  /// An estimate, because Gemini reports the real count only with its answer.
  final int pendingTokens;
  final EditAnswer? answer;
  final Object? error;

  bool get isWorking => switch (phase) {
    PromptPhase.reading || PromptPhase.finding || PromptPhase.fixing => true,
    PromptPhase.idle || PromptPhase.done || PromptPhase.failed => false,
  };

  PromptStatus copyWith({
    PromptPhase? phase,
    int? readFrames,
    int? totalFrames,
    int? pendingTokens,
    EditAnswer? answer,
    Object? error,
  }) => PromptStatus(
    phase: phase ?? this.phase,
    readFrames: readFrames ?? this.readFrames,
    totalFrames: totalFrames ?? this.totalFrames,
    pendingTokens: pendingTokens ?? this.pendingTokens,
    answer: answer ?? this.answer,
    error: error ?? this.error,
  );
}
