import 'package:flutter/material.dart';

import '../../design/design.dart';
import '../app_loader.dart';
import '../press_scale.dart';
import 'prompt_constants.dart';

/// Where the user describes the part to keep.
class PromptComposer extends StatelessWidget {
  const PromptComposer({
    super.key,
    required this.field,
    required this.hint,
    required this.isWorking,
    required this.onSend,
  });

  final TextEditingController field;
  final String hint;
  final bool isWorking;

  /// Null while a prompt cannot be sent yet.
  final VoidCallback? onSend;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Material(
      color: AppColors.surface,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSizes.cardRadius),
        side: const BorderSide(color: AppColors.outline),
      ),
      child: Stack(
        children: [
          Padding(
            padding: const EdgeInsets.all(AppSpacing.small),
            child: Row(
              children: [
                const SizedBox(width: AppSpacing.small),
                Expanded(
                  child: TextField(
                    controller: field,
                    enabled: !isWorking,
                    minLines: 1,
                    maxLines: 3,
                    maxLength: PromptConstants.maxLength,
                    textInputAction: TextInputAction.send,
                    onSubmitted: (_) => onSend?.call(),
                    style: textTheme.titleMedium,
                    cursorColor: AppColors.selection,
                    decoration: InputDecoration.collapsed(
                      hintText: hint,
                      hintStyle: textTheme.bodyLarge,
                    ).copyWith(counterText: ''),
                  ),
                ),
                const SizedBox(width: AppSpacing.small),
                ValueListenableBuilder(
                  valueListenable: field,
                  builder: (context, value, _) => SendButton(
                    isWorking: isWorking,
                    onSend: value.text.trim().isEmpty ? null : onSend,
                  ),
                ),
              ],
            ),
          ),
          if (isWorking && !MediaQuery.disableAnimationsOf(context))
            const Positioned(
              left: 0,
              right: 0,
              top: 0,
              height: AppSizes.workingLineHeight,
              child: _WorkingLine(),
            ),
        ],
      ),
    );
  }
}

class SendButton extends StatelessWidget {
  const SendButton({super.key, required this.isWorking, required this.onSend});

  final bool isWorking;
  final VoidCallback? onSend;

  @override
  Widget build(BuildContext context) {
    final isReady = onSend != null && !isWorking;
    return PressScale(
      child: Semantics(
        button: true,
        enabled: isReady,
        label: 'Send',
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: isReady ? onSend : null,
          child: AnimatedContainer(
            duration: AppMotion.of(context, AppMotion.quick),
            width: AppSizes.sendButton,
            height: AppSizes.sendButton,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: isReady ? AppColors.action : AppColors.surfaceRaised,
              borderRadius: BorderRadius.circular(AppSizes.sendRadius),
            ),
            child: isWorking
                ? const AppLoader()
                : Icon(
                    Icons.arrow_upward,
                    size: AppSizes.smallIcon,
                    color: isReady
                        ? AppColors.onAction
                        : AppColors.textSecondary,
                  ),
          ),
        ),
      ),
    );
  }
}

/// A light that runs along the top edge while the app works.
class _WorkingLine extends StatefulWidget {
  const _WorkingLine();

  @override
  State<_WorkingLine> createState() => _WorkingLineState();
}

class _WorkingLineState extends State<_WorkingLine>
    with SingleTickerProviderStateMixin {
  late final AnimationController _run = AnimationController(
    vsync: this,
    duration: AppMotion.workingLine,
  )..repeat();

  late final Animation<Offset> _position = Tween(
    begin: const Offset(-1, 0),
    end: const Offset(1 / AppSizes.workingLineShare, 0),
  ).chain(CurveTween(curve: Curves.easeInOut)).animate(_run);

  @override
  void dispose() {
    _run.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FractionallySizedBox(
      alignment: Alignment.centerLeft,
      widthFactor: AppSizes.workingLineShare,
      child: SlideTransition(
        position: _position,
        child: const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                Colors.transparent,
                AppColors.textPrimary,
                Colors.transparent,
              ],
            ),
          ),
        ),
      ),
    );
  }
}
