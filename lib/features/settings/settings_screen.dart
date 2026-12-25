import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../design/design.dart';
import 'account_section.dart';
import 'preview_sections.dart';
import 'profile_section.dart';
import 'usage_section.dart';

typedef _SettingsTab = ({String label, IconData icon, Widget section});

const List<_SettingsTab> _tabs = [
  (label: 'Profile', icon: Icons.person_outline, section: ProfileSection()),
  (label: 'Account', icon: Icons.key_outlined, section: AccountSection()),
  (
    label: 'Notifications',
    icon: Icons.notifications_none,
    section: NotificationsSection(),
  ),
  (label: 'Usage', icon: Icons.bar_chart, section: UsageSection()),
  (
    label: 'Billing',
    icon: Icons.credit_card_outlined,
    section: BillingSection(),
  ),
  (label: 'Team', icon: Icons.people_outline, section: TeamSection()),
];

/// The highlight follows a tap or a swipe between the sections.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen>
    with SingleTickerProviderStateMixin {
  TabController? _controller;
  int _openTab = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _controller ??= TabController(
      length: _tabs.length,
      vsync: this,
      animationDuration: AppMotion.of(context, AppMotion.standard),
    )..addListener(_onTabChanged);
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  /// The controller also reports the end of the same change.
  void _onTabChanged() {
    final tab = _controller?.index ?? 0;
    if (tab == _openTab) return;
    _openTab = tab;
    HapticFeedback.selectionClick();
    FocusScope.of(context).unfocus();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.editorBackground,
      appBar: AppBar(
        title: const Text('Settings', style: AppTypography.label),
        centerTitle: true,
        scrolledUnderElevation: 0,
      ),
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            _tabBar(),
            Expanded(
              child: TabBarView(
                controller: _controller,
                children: [for (final tab in _tabs) tab.section],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _tabBar() {
    return TabBar(
      controller: _controller,
      isScrollable: true,
      tabAlignment: TabAlignment.start,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.medium),
      labelPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.medium),
      labelStyle: AppTypography.chip,
      labelColor: AppColors.textPrimary,
      unselectedLabelColor: AppColors.textSecondary,
      dividerColor: Colors.transparent,
      overlayColor: const WidgetStatePropertyAll(Colors.transparent),
      splashFactory: NoSplash.splashFactory,
      indicatorSize: TabBarIndicatorSize.tab,
      indicatorPadding: const EdgeInsets.symmetric(vertical: AppSpacing.tiny),
      indicator: BoxDecoration(
        color: AppColors.surfaceRaised,
        borderRadius: BorderRadius.circular(AppSizes.radius),
      ),
      tabs: [
        for (final tab in _tabs)
          Tab(
            child: Row(
              spacing: AppSpacing.small,
              children: [
                Icon(tab.icon, size: AppSizes.smallIcon),
                Text(tab.label),
              ],
            ),
          ),
      ],
    );
  }
}
