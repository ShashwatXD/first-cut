import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../design/design.dart';

/// One tab of the settings: a title, a line about it, and its groups.
class SettingsSection extends StatelessWidget {
  const SettingsSection({
    super.key,
    required this.title,
    required this.detail,
    required this.children,
    this.isPreview = false,
  });

  final String title;
  final String detail;

  /// Marks a section that only shows how it will look.
  final bool isPreview;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.large,
        AppSpacing.large,
        AppSpacing.large,
        AppSpacing.extraLarge + MediaQuery.paddingOf(context).bottom,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            spacing: AppSpacing.medium,
            children: [
              Flexible(child: Text(title, style: textTheme.headlineLarge)),
              if (isPreview) const _PreviewBadge(),
            ],
          ),
          const SizedBox(height: AppSpacing.small),
          Text(detail, style: textTheme.bodyLarge),
          const SizedBox(height: AppSpacing.large),
          ...children,
        ],
      ),
    );
  }
}

class _PreviewBadge extends StatelessWidget {
  const _PreviewBadge();

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.selectionTint,
        borderRadius: BorderRadius.circular(AppSizes.radius),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.small,
          vertical: AppSpacing.tiny,
        ),
        child: Text(
          'Preview',
          style: AppTypography.chip.copyWith(color: AppColors.selection),
        ),
      ),
    );
  }
}

/// A heading with a card that holds rows.
class SettingsGroup extends StatelessWidget {
  const SettingsGroup({super.key, this.heading, required this.children});

  final String? heading;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.large),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (heading case final heading?)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.small),
              child: Text(
                heading,
                style: Theme.of(context).textTheme.labelMedium,
              ),
            ),
          Material(
            color: AppColors.surface,
            clipBehavior: Clip.antiAlias,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppSizes.cardRadius),
              side: const BorderSide(color: AppColors.outline),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (index, child) in children.indexed) ...[
                  if (index > 0)
                    const Divider(height: 1, color: AppColors.outline),
                  child,
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class SettingsRow extends StatelessWidget {
  const SettingsRow({
    super.key,
    required this.title,
    this.detail,
    this.leading,
    this.trailing,
  });

  final String title;
  final String? detail;
  final Widget? leading;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.medium),
      child: Row(
        spacing: AppSpacing.medium,
        children: [
          ?leading,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: textTheme.titleMedium),
                if (detail case final detail?)
                  Text(detail, style: textTheme.labelMedium),
              ],
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

/// The whole row is the touch area. The thumb stretches under the finger and
/// then slides over.
class SettingsSwitchRow extends StatefulWidget {
  const SettingsSwitchRow({
    super.key,
    required this.title,
    required this.detail,
    required this.isOn,
    required this.onChanged,
  });

  final String title;
  final String detail;
  final bool isOn;
  final ValueChanged<bool> onChanged;

  @override
  State<SettingsSwitchRow> createState() => _SettingsSwitchRowState();
}

class _SettingsSwitchRowState extends State<SettingsSwitchRow> {
  bool _isPressed = false;

  void _toggle() {
    HapticFeedback.lightImpact();
    widget.onChanged(!widget.isOn);
  }

  @override
  Widget build(BuildContext context) {
    return MergeSemantics(
      child: Semantics(
        toggled: widget.isOn,
        child: InkWell(
          onTap: _toggle,
          onHighlightChanged: (isPressed) =>
              setState(() => _isPressed = isPressed),
          child: SettingsRow(
            title: widget.title,
            detail: widget.detail,
            trailing: _switch(context),
          ),
        ),
      ),
    );
  }

  Widget _switch(BuildContext context) {
    final duration = AppMotion.of(context, AppMotion.standard);
    return AnimatedContainer(
      duration: duration,
      curve: AppMotion.settle,
      width: AppSizes.switchWidth,
      height: AppSizes.switchHeight,
      padding: const EdgeInsets.all(AppSizes.switchInset),
      alignment: widget.isOn ? Alignment.centerRight : Alignment.centerLeft,
      decoration: BoxDecoration(
        color: widget.isOn ? AppColors.action : AppColors.surfaceRaised,
        borderRadius: BorderRadius.circular(AppSizes.switchHeight),
      ),
      child: AnimatedContainer(
        duration: duration,
        curve: AppMotion.settle,
        width: _isPressed
            ? AppSizes.switchPressedThumbWidth
            : AppSizes.switchThumb,
        height: AppSizes.switchThumb,
        decoration: BoxDecoration(
          color: widget.isOn ? AppColors.onAction : AppColors.textSecondary,
          borderRadius: BorderRadius.circular(AppSizes.switchThumb),
        ),
      ),
    );
  }
}

/// Equal choices with a highlight that slides to the picked one.
class SlidingChoice extends StatelessWidget {
  const SlidingChoice({
    super.key,
    required this.labels,
    required this.selectedIndex,
    required this.onPick,
  });

  final List<String> labels;
  final int selectedIndex;
  final ValueChanged<int> onPick;

  @override
  Widget build(BuildContext context) {
    final duration = AppMotion.of(context, AppMotion.standard);
    return Container(
      height: AppSizes.choiceHeight,
      padding: const EdgeInsets.all(AppSpacing.tiny),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppSizes.radius),
      ),
      child: Stack(
        children: [
          AnimatedAlign(
            duration: duration,
            curve: AppMotion.settle,
            alignment: Alignment(
              2 * selectedIndex / (labels.length - 1) - 1,
              0,
            ),
            child: FractionallySizedBox(
              widthFactor: 1 / labels.length,
              heightFactor: 1,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: AppColors.surfaceRaised,
                  borderRadius: BorderRadius.circular(AppSizes.sendRadius),
                ),
              ),
            ),
          ),
          Row(
            children: [
              for (final (index, label) in labels.indexed)
                Expanded(
                  child: Semantics(
                    button: true,
                    selected: index == selectedIndex,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () {
                        HapticFeedback.selectionClick();
                        onPick(index);
                      },
                      child: Center(
                        child: AnimatedDefaultTextStyle(
                          duration: duration,
                          style: AppTypography.chip.copyWith(
                            color: index == selectedIndex
                                ? AppColors.textPrimary
                                : AppColors.textSecondary,
                          ),
                          child: Text(label),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
