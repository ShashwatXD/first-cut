import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../design/design.dart';
import '../../providers/providers.dart';
import '../../widgets/widgets.dart';
import '../editor/prompt_errors.dart';

/// Improves the prompt. Until the new text is changed, it is an undo button.
class ImprovePromptButton extends ConsumerWidget {
  const ImprovePromptButton({super.key, required this.field});

  final TextEditingController field;

  void _show(String prompt) => field.value = TextEditingValue(
    text: prompt,
    selection: TextSelection.collapsed(offset: prompt.length),
  );

  Future<void> _improve(BuildContext context, WidgetRef ref) async {
    final prompt = field.text;
    HapticFeedback.selectionClick();
    try {
      final improved = await ref
          .read(improvedPromptProvider.notifier)
          .improve(prompt);
      // The user may have typed on while the AI was working.
      if (!context.mounted || improved == null || field.text != prompt) return;
      _show(improved);
    } on Object catch (error) {
      if (context.mounted) showMessage(context, promptErrorOf(error).message);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final prompt = ref.watch(improvedPromptProvider);
    return ValueListenableBuilder(
      valueListenable: field,
      builder: (context, value, _) {
        final hasText = value.text.trim().isNotEmpty;
        final canUndo = hasText && value.text == prompt.improved;
        return SquareIconButton(
          icon: canUndo ? AppIcons.undo : AppIcons.sparkle,
          label: canUndo ? 'Undo' : 'Improve prompt',
          isLit: hasText,
          isWorking: prompt.isWorking,
          onTap: !hasText
              ? null
              : canUndo
              ? () => _show(prompt.original)
              : () => _improve(context, ref),
        );
      },
    );
  }
}
