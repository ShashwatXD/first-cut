import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../design/design.dart';
import '../models/models.dart';
import 'app_modal.dart';
import 'pressable.dart';
import 'resolution_constants.dart';

class ResolutionButton extends StatefulWidget {
  const ResolutionButton({
    super.key,
    required this.resolution,
    required this.onChanged,
    this.hasIcon = true,
  });

  final OutputResolution resolution;
  final ValueChanged<OutputResolution>? onChanged;
  final bool hasIcon;

  @override
  State<ResolutionButton> createState() => _ResolutionButtonState();
}

class _ResolutionButtonState extends State<ResolutionButton> {
  final _link = LayerLink();

  Future<void> _open() async {
    final picked = await showAppPopover<OutputResolution>(
      context,
      link: _link,
      width: AppSizes.smallMenuWidth,
      isRightAligned: true,
      builder: (_) => _ResolutionMenu(current: widget.resolution),
    );
    if (!mounted || picked == null || picked == widget.resolution) return;
    HapticFeedback.selectionClick();
    widget.onChanged?.call(picked);
  }

  @override
  Widget build(BuildContext context) {
    final isEnabled = widget.onChanged != null;
    return CompositedTransformTarget(
      link: _link,
      child: Pressable(
        label: 'Output resolution',
        onTap: isEnabled ? _open : null,
        child: Opacity(
          opacity: isEnabled ? 1 : AppMotion.waitingOpacity,
          child: SizedBox(
            height: AppSizes.sendButton,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: AppSpacing.tiny,
              children: [
                if (widget.hasIcon)
                  Transform.flip(
                    flipX: true,
                    child: const Icon(
                      AppIcons.frameInFrame,
                      size: AppSizes.smallIcon,
                      color: AppColors.textSecondary,
                    ),
                  ),
                Text(widget.resolution.label, style: AppTypography.time),
                const Icon(
                  AppIcons.caretDown,
                  size: AppSizes.caret,
                  color: AppColors.textSecondary,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ResolutionMenu extends StatelessWidget {
  const _ResolutionMenu({required this.current});

  final OutputResolution current;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.tiny),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final resolution in OutputResolution.values)
            Pressable(
              isPicked: resolution == current,
              onTap: () => Navigator.pop(context, resolution),
              child: Container(
                height: AppSizes.drawerRowHeight,
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.medium,
                ),
                child: Row(
                  spacing: AppSpacing.small,
                  children: [
                    Expanded(
                      child: Text(
                        resolution.label,
                        style: AppTypography.label.copyWith(
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    if (ResolutionConstants.hints[resolution] case final hint?)
                      Text(hint, style: AppTypography.time),
                    SizedBox(
                      width: AppSpacing.large,
                      child: resolution == current
                          ? const Icon(
                              AppIcons.check,
                              size: AppSizes.stepIcon,
                              color: AppColors.textPrimary,
                            )
                          : null,
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
