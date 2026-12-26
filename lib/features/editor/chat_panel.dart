import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../design/design.dart';
import '../../providers/providers.dart';
import '../../widgets/widgets.dart';
import 'editor_ui_constants.dart';
import 'prompt_progress.dart';
import 'slide_panel.dart';
import 'time_text.dart';

/// The one place for the request, the steps of the AI and its answer.
class ChatPanel extends StatelessWidget {
  const ChatPanel({
    super.key,
    required this.turns,
    required this.sentPrompt,
    required this.status,
    required this.answer,
    required this.result,
    required this.isTall,
    required this.isAnswerNew,
    required this.height,
    required this.onRevealed,
    required this.onSuggestion,
    required this.onClose,
  });

  final List<ChatTurn> turns;

  /// The prompt that the AI works on now.
  final String? sentPrompt;
  final PromptStatus status;

  /// The answer of the last turn, if the cut did not change after it.
  final EditAnswer? answer;
  final String result;

  /// A small panel has only the last answer, so the timeline fits too.
  final bool isTall;
  final bool isAnswerNew;
  final double height;
  final VoidCallback onRevealed;
  final ValueChanged<String> onSuggestion;
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context) {
    final sentPrompt = this.sentPrompt;
    return SlidePanel(
      title: EditorUiConstants.chat,
      detail: EditorUiConstants.chatDetail,
      closeIcon: AppIcons.down,
      closeLabel: EditorUiConstants.closeChat,
      onClose: onClose,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          minHeight: isTall ? height : 0,
          maxHeight: height,
        ),
        child: Align(
          alignment: Alignment.topCenter,
          heightFactor: isTall ? null : 1,
          // From the bottom, so the newest message is the one in view.
          child: EdgeFade.fromBottom(
            // A new request starts at the bottom again.
            key: ValueKey(sentPrompt),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpacing.medium,
              children: [
                for (final (index, turn) in turns.indexed)
                  ..._messagesOf(turn, index),
                if (sentPrompt != null) ...[
                  FocusIn(child: UserMessage(sentPrompt)),
                  PromptSteps(status: status),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _messagesOf(ChatTurn turn, int index) {
    final isLast = index == turns.length - 1 && sentPrompt == null;
    if (!isTall && !isLast) return const [];
    final answer = isLast ? this.answer : null;
    return [
      if (isTall) UserMessage(turn.prompt),
      if (turn.reply.isNotEmpty || turn.calls.isNotEmpty)
        _AiMessage(
          key: ValueKey(index),
          turn: turn,
          result: answer == null ? null : result,
          isLast: isLast,
          onRevealed: isLast && isAnswerNew ? onRevealed : null,
        ),
      if (answer != null && answer.suggestions.isNotEmpty)
        EdgeFade(
          child: Row(
            spacing: AppSpacing.small,
            children: [
              for (final suggestion in answer.suggestions)
                TapChip(
                  label: suggestion,
                  onTap: () => onSuggestion(suggestion),
                ),
            ],
          ),
        ),
    ];
  }
}

/// The last thing that was said, in one line. A tap opens the whole chat.
class ChatLine extends StatelessWidget {
  const ChatLine({super.key, required this.turn, required this.onOpen});

  final ChatTurn turn;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      label: EditorUiConstants.openChat,
      onTap: onOpen,
      child: SizedBox(
        height: AppSizes.sendButton,
        child: Row(
          spacing: AppSpacing.small,
          children: [
            const Icon(
              AppIcons.chat,
              size: AppSizes.stepIcon,
              color: AppColors.textSecondary,
            ),
            Expanded(
              child: Text(
                turn.reply.isEmpty ? turn.prompt : turn.reply,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.time,
              ),
            ),
            const Icon(
              AppIcons.up,
              size: AppSizes.stepIcon,
              color: AppColors.textSecondary,
            ),
          ],
        ),
      ),
    );
  }
}

class UserMessage extends StatelessWidget {
  const UserMessage(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerRight,
      child: FractionallySizedBox(
        widthFactor: AppSizes.bubbleMaxShare,
        child: Align(
          alignment: Alignment.centerRight,
          child: Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.medium,
              vertical: AppSpacing.small,
            ),
            decoration: BoxDecoration(
              color: AppColors.surfaceRaised,
              borderRadius: BorderRadius.circular(AppSizes.cardRadius),
            ),
            child: Text(text, style: AppTypography.chip),
          ),
        ),
      ),
    );
  }
}

class _AiMessage extends StatefulWidget {
  const _AiMessage({
    super.key,
    required this.turn,
    required this.result,
    required this.isLast,
    required this.onRevealed,
  });

  final ChatTurn turn;
  final bool isLast;

  /// What came out of the last request. Older turns show their tools.
  final String? result;

  /// Only a new answer appears word by word.
  final VoidCallback? onRevealed;

  @override
  State<_AiMessage> createState() => _AiMessageState();
}

class _AiMessageState extends State<_AiMessage> {
  @override
  void initState() {
    super.initState();
    if (!widget.isLast) return;
    // A long answer opens at its first line, not at its end.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      Scrollable.ensureVisible(context, alignment: 1);
      final position = Scrollable.of(context).position;
      if (position.pixels == 0) return;
      // The fade must not cover the first line.
      position.jumpTo(
        math.min(position.pixels + AppSizes.edgeFade, position.maxScrollExtent),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final turn = widget.turn;
    final result = widget.result;
    final hasWork = result != null || turn.calls.isNotEmpty;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSpacing.medium,
      children: [
        const StepTile(AppIcons.sparkle),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: AppSpacing.tiny,
            children: [
              if (hasWork)
                Row(
                  spacing: AppSpacing.small,
                  children: [
                    Icon(
                      result == null ? AppIcons.scissors : AppIcons.check,
                      size: AppSizes.stepIcon,
                      color: AppColors.textSecondary,
                    ),
                    Expanded(
                      child: Text(
                        result ?? _describeWork(),
                        style: AppTypography.time,
                      ),
                    ),
                  ],
                ),
              if (turn.reply.isNotEmpty)
                _Words(turn.reply, onRevealed: widget.onRevealed),
            ],
          ),
        ),
      ],
    );
  }

  /// Like "remove_part ×2 · 3 clips · 9.0s".
  String _describeWork() {
    final counts = <String, int>{};
    final turn = widget.turn;
    for (final call in turn.calls) {
      counts.update(call.name, (count) => count + 1, ifAbsent: () => 1);
    }
    return [
      for (final MapEntry(key: name, value: count) in counts.entries)
        count == 1 ? name : '$name ×$count',
      turn.clipCount == 1 ? '1 clip' : '${turn.clipCount} clips',
      secondsText(turn.length),
    ].join(' · ');
  }
}

/// The words come in one after the other. The answer itself is already whole.
class _Words extends StatefulWidget {
  const _Words(this.text, {required this.onRevealed});

  final String text;
  final VoidCallback? onRevealed;

  @override
  State<_Words> createState() => _WordsState();
}

class _WordsState extends State<_Words> {
  late final _isNew = widget.onRevealed != null;

  @override
  Widget build(BuildContext context) {
    if (!_isNew) return Text(widget.text, style: AppTypography.chip);
    final words = widget.text.split(' ');
    return FocusIn(
      child: TweenAnimationBuilder(
        tween: Tween<double>(begin: 0, end: 1),
        duration: AppMotion.of(context, AppMotion.word * words.length),
        onEnd: () => widget.onRevealed?.call(),
        builder: (_, progress, _) {
          final shown = progress * (words.length + AppMotion.fadingWords);
          return Text.rich(
            TextSpan(
              children: [
                for (final (index, word) in words.indexed)
                  TextSpan(
                    text: index == 0 ? word : ' $word',
                    style: TextStyle(
                      color: AppColors.textPrimary.withValues(
                        alpha: ((shown - index) / AppMotion.fadingWords).clamp(
                          0,
                          1,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            style: AppTypography.chip,
          );
        },
      ),
    );
  }
}
