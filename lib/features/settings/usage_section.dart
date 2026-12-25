import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../design/design.dart';
import 'settings_constants.dart';
import 'settings_widgets.dart';

/// Shows sample numbers until the app counts cuts.
class UsageSection extends StatefulWidget {
  const UsageSection({super.key});

  @override
  State<UsageSection> createState() => _UsageSectionState();
}

class _UsageSectionState extends State<UsageSection> {
  int _period = 0;

  @override
  Widget build(BuildContext context) {
    final cuts = SettingsConstants.sampleCuts.values.elementAt(_period);
    final total = cuts.reduce((sum, count) => sum + count);
    return SettingsSection(
      title: 'Usage',
      detail: 'Sample numbers. The app does not count cuts yet.',
      isPreview: true,
      children: [
        SlidingChoice(
          labels: SettingsConstants.sampleCuts.keys.toList(),
          selectedIndex: _period,
          onPick: (period) => setState(() => _period = period),
        ),
        const SizedBox(height: AppSpacing.medium),
        SettingsGroup(
          children: [
            Padding(
              padding: const EdgeInsets.all(AppSpacing.medium),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TweenAnimationBuilder(
                    tween: IntTween(begin: 0, end: total),
                    duration: AppMotion.of(context, AppMotion.entrance),
                    curve: AppMotion.settle,
                    builder: (context, count, _) =>
                        Text('$count', style: AppTypography.display),
                  ),
                  Text('cuts', style: Theme.of(context).textTheme.labelMedium),
                  const SizedBox(height: AppSpacing.large),
                  _Bars(key: ValueKey(_period), values: cuts),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// Bars that grow from the bottom one after another.
class _Bars extends StatelessWidget {
  const _Bars({super.key, required this.values});

  final List<int> values;

  @override
  Widget build(BuildContext context) {
    final highest = values.reduce(math.max);
    return SizedBox(
      height: AppSizes.usageChartHeight,
      child: TweenAnimationBuilder(
        tween: Tween<double>(begin: 0, end: 1),
        duration: AppMotion.of(context, AppMotion.collage),
        builder: (context, progress, _) => Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          spacing: AppSpacing.small,
          children: [
            for (final (index, value) in values.indexed)
              Expanded(
                child: FractionallySizedBox(
                  alignment: Alignment.bottomCenter,
                  heightFactor: value / highest * _growthOf(index, progress),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: value == highest
                          ? AppColors.selection
                          : AppColors.surfaceRaised,
                      borderRadius: BorderRadius.circular(AppSpacing.small),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  double _growthOf(int index, double progress) {
    final start = (1 - AppMotion.clipShare) * index / values.length;
    return Interval(
      start,
      start + AppMotion.clipShare,
      curve: AppMotion.settle,
    ).transform(progress);
  }
}
