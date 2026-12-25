import 'package:flutter/material.dart';

import '../design/design.dart';

/// The outlined field for one line of text.
class AppTextField extends StatelessWidget {
  const AppTextField({
    super.key,
    required this.controller,
    required this.hint,
    this.leading,
    this.error,
    this.isSecret = false,
    this.maxLength,
    this.keyboardType,
    this.textCapitalization = TextCapitalization.none,
    this.autofillHints,
    this.onSubmitted,
  });

  final TextEditingController controller;
  final String hint;
  final Widget? leading;
  final String? error;

  /// Hides the text, and keeps it away from the keyboard's suggestions.
  final bool isSecret;
  final int? maxLength;
  final TextInputType? keyboardType;
  final TextCapitalization textCapitalization;
  final List<String>? autofillHints;
  final VoidCallback? onSubmitted;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return TextField(
      controller: controller,
      obscureText: isSecret,
      autocorrect: !isSecret,
      enableSuggestions: !isSecret,
      maxLength: maxLength,
      keyboardType: keyboardType,
      textCapitalization: textCapitalization,
      autofillHints: autofillHints,
      textInputAction: TextInputAction.done,
      onSubmitted: (_) => onSubmitted?.call(),
      style: textTheme.titleMedium,
      cursorColor: AppColors.selection,
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: textTheme.bodyLarge,
        prefixIcon: leading,
        errorText: error,
        counterText: '',
        filled: true,
        fillColor: AppColors.field,
        enabledBorder: _border(AppColors.cardOutline),
        focusedBorder: _border(AppColors.textSecondary),
        errorBorder: _border(AppColors.danger),
        focusedErrorBorder: _border(AppColors.danger),
      ),
    );
  }

  OutlineInputBorder _border(Color color) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(AppSizes.radius),
    borderSide: BorderSide(color: color),
  );
}
