import 'package:flutter/material.dart';

import '../design/design.dart';
import 'square_icon_button.dart';

Future<T?> showAppModal<T>(
  BuildContext context, {
  required WidgetBuilder builder,
}) {
  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: true,
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    barrierColor: AppColors.modalBarrier,
    transitionDuration: AppMotion.of(context, AppMotion.standard),
    pageBuilder: (context, _, _) => builder(context),
    transitionBuilder: (context, animation, _, child) {
      final settled = CurvedAnimation(
        parent: animation,
        curve: AppMotion.settle,
        reverseCurve: Curves.easeIn,
      );
      return FadeTransition(
        opacity: settled,
        child: ScaleTransition(
          scale: Tween(
            begin: AppMotion.modalStartScale,
            end: 1.0,
          ).animate(settled),
          child: child,
        ),
      );
    },
  );
}

Future<T?> showAppPopover<T>(
  BuildContext context, {
  required LayerLink link,
  required WidgetBuilder builder,
  double width = AppSizes.menuWidth,
  bool isRightAligned = false,
}) {
  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: true,
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    barrierColor: Colors.transparent,
    transitionDuration: AppMotion.of(context, AppMotion.quick),
    pageBuilder: (context, _, _) => Align(
      alignment: Alignment.topLeft,
      child: CompositedTransformFollower(
        link: link,
        targetAnchor: isRightAligned ? Alignment.topRight : Alignment.topLeft,
        followerAnchor: isRightAligned
            ? Alignment.bottomRight
            : Alignment.bottomLeft,
        offset: const Offset(0, -AppSpacing.small),
        child: Container(
          width: width,
          decoration: BoxDecoration(
            color: AppColors.cardTop,
            border: Border.all(color: AppColors.cardOutline),
            borderRadius: BorderRadius.circular(AppSizes.cardRadius),
          ),
          child: Material(
            type: MaterialType.transparency,
            child: builder(context),
          ),
        ),
      ),
    ),
  );
}

class AppModal extends StatelessWidget {
  const AppModal({
    super.key,
    required this.title,
    required this.detail,
    required this.actions,
    this.child,
  });

  final String title;
  final String detail;
  final Widget? child;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final frameRadius = BorderRadius.circular(
      AppSizes.panelRadius + AppSizes.modalFrame,
    );
    return Dialog(
      backgroundColor: AppColors.modalFrame,
      insetPadding: const EdgeInsets.all(AppSpacing.medium),
      shape: RoundedRectangleBorder(borderRadius: frameRadius),
      child: Padding(
        padding: const EdgeInsets.all(AppSizes.modalFrame),
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppSizes.panelRadius),
            gradient: AppColors.cardFill,
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.large),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _header(context),
                const SizedBox(height: AppSpacing.large),
                if (child case final child?) ...[
                  child,
                  const SizedBox(height: AppSpacing.large),
                ],
                Wrap(
                  alignment: WrapAlignment.end,
                  spacing: AppSpacing.small,
                  runSpacing: AppSpacing.small,
                  children: actions,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _header(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSpacing.medium,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: AppSpacing.tiny,
            children: [
              Text(title, style: textTheme.titleMedium),
              Text(detail, style: textTheme.labelMedium),
            ],
          ),
        ),
        SquareIconButton(
          icon: AppIcons.close,
          label: 'Close',
          onTap: () => Navigator.pop(context),
        ),
      ],
    );
  }
}
