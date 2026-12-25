import 'package:flutter/material.dart';

import '../design/design.dart';
import 'prompt_constants.dart';

class PromptField extends StatelessWidget {
  const PromptField({
    super.key,
    required this.controller,
    required this.hint,
    this.isEnabled = true,
    this.onSend,
  });

  final TextEditingController controller;
  final String hint;
  final bool isEnabled;

  final VoidCallback? onSend;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final onSend = this.onSend;
    return TextField(
      controller: controller,
      enabled: isEnabled,
      minLines: 1,
      maxLines: PromptConstants.maxLines,
      maxLength: PromptConstants.maxLength,
      textInputAction: onSend == null
          ? TextInputAction.done
          : TextInputAction.send,
      onSubmitted: (_) => onSend?.call(),
      onTapOutside: onSend == null
          ? (_) => FocusScope.of(context).unfocus()
          : null,
      style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w400),
      cursorColor: AppColors.selection,
      decoration: InputDecoration.collapsed(
        hintText: hint,
        hintStyle: textTheme.bodyLarge?.copyWith(color: AppColors.textHint),
      ).copyWith(counterText: ''),
    );
  }
}
