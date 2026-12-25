import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../config/app_config.dart';
import '../../design/design.dart';
import '../../providers/providers.dart';
import 'settings_constants.dart';
import 'settings_widgets.dart';

class UsageSection extends ConsumerStatefulWidget {
  const UsageSection({super.key});

  @override
  ConsumerState<UsageSection> createState() => _UsageSectionState();
}

class _UsageSectionState extends ConsumerState<UsageSection> {
  int _period = 0;

  @override
  void initState() {
    super.initState();
    // The saved count can be from yesterday if the app stayed open.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(tokensUsedTodayProvider.notifier).refresh();
    });
  }

  @override
  Widget build(BuildContext context) {
    final cuts = SettingsConstants.sampleCuts.values.elementAt(_period);
    return SettingsSection(
      title: 'Usage',
      detail: 'What you used in First Cut.',
      children: [
        _tokens(),
        SettingsGroup(
          heading: 'Cuts (sample numbers, not counted yet)',
          children: [
            Padding(
              padding: const EdgeInsets.all(AppSpacing.medium),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SlidingChoice(
                    labels: SettingsConstants.sampleCuts.keys.toList(),
                    selectedIndex: _period,
                    onPick: (period) => setState(() => _period = period),
                  ),
                  const SizedBox(height: AppSpacing.medium),
                  _BigNumber(
                    value: cuts.reduce((sum, count) => sum + count),
                    label: 'cuts',
                  ),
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

  Widget _tokens() {
    final limit = AppConfig.instance.aiTokenLimit;
    final left = math.max<int>(0, limit - ref.watch(tokensUsedTodayProvider));
    return SettingsGroup(
      heading: 'AI tokens today',
      children: [
        Padding(
          padding: const EdgeInsets.all(AppSpacing.medium),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _BigNumber(
                value: left,
                label: 'left of ${_formatted(context, limit)}',
              ),
              const SizedBox(height: AppSpacing.medium),
              LinearProgressIndicator(
                value: left / limit,
                minHeight: AppSizes.usageLineHeight,
                color: AppColors.selection,
                backgroundColor: AppColors.surfaceRaised,
                borderRadius: BorderRadius.circular(AppSizes.usageLineHeight),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

String _formatted(BuildContext context, int number) =>
    MaterialLocalizations.of(context).formatDecimal(number);

/// Counts up to its value.
class _BigNumber extends StatelessWidget {
  const _BigNumber({required this.value, required this.label});

  final int value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TweenAnimationBuilder(
          tween: IntTween(begin: 0, end: value),
          duration: AppMotion.of(context, AppMotion.entrance),
          curve: AppMotion.settle,
          builder: (context, count, _) =>
              Text(_formatted(context, count), style: AppTypography.display),
        ),
        Text(label, style: Theme.of(context).textTheme.labelMedium),
      ],
    );
  }
}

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
