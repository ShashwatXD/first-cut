import 'package:flutter/material.dart';

import '../design/design.dart';
import 'square_icon_button.dart';

/// The only way to open a modal in the app. [builder] returns an [AppModal].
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

/// A title with a cross, any content, and the buttons at the end.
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
            gradient: const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [AppColors.cardTop, AppColors.cardBottom],
            ),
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
          icon: Icons.close,
          label: 'Close',
          onTap: () => Navigator.pop(context),
        ),
      ],
    );
  }
}
