import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../providers/providers.dart';
import '../../widgets/widgets.dart';
import 'settings_constants.dart';
import 'settings_widgets.dart';

class AccountSection extends ConsumerWidget {
  const AccountSection({super.key});

  Future<void> _logOut(WidgetRef ref) async {
    HapticFeedback.mediumImpact();
    await ref.read(userProvider.notifier).logOut();
  }

  Future<void> _clearData(BuildContext context, WidgetRef ref) async {
    HapticFeedback.mediumImpact();
    final isConfirmed = await showAppModal<bool>(
      context,
      builder: (context) => AppModal(
        title: SettingsConstants.clearDataQuestion,
        detail: SettingsConstants.clearDataWarning,
        actions: [
          AppButton(
            label: SettingsConstants.cancel,
            onTap: () => Navigator.pop(context, false),
          ),
          AppButton(
            label: SettingsConstants.clearData,
            isDangerous: true,
            onTap: () => Navigator.pop(context, true),
          ),
        ],
      ),
    );
    if (isConfirmed != true || !context.mounted) return;
    await runAndReport(
      context,
      ref.read(clearDataProvider),
      doneMessage: SettingsConstants.clearDataDone,
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(userProvider);
    return SettingsSection(
      title: 'Account',
      detail: 'Everything here is saved only on this phone.',
      children: [
        if (user != null) ...[
          SettingsGroup(
            heading: 'Your answers',
            children: [
              if (user.role case final role?)
                AppRow(title: role.label, detail: 'What describes you'),
              if (user.videoKind case final videoKind?)
                AppRow(title: videoKind.label, detail: 'What you make'),
              if (user.heardFrom case final heardFrom?)
                AppRow(
                  title: heardFrom.label,
                  detail: 'How you heard about us',
                ),
            ],
          ),
          SettingsGroup(
            heading: 'Session',
            children: [
              AppRow(
                title: 'Logged in as ${user.name}',
                detail: 'Your Gemini key stays when you log out',
                trailing: AppButton(
                  label: 'Log out',
                  onTap: () => _logOut(ref),
                ),
              ),
            ],
          ),
        ],
        SettingsGroup(
          heading: 'Data',
          children: [
            AppRow(
              title: 'Start fresh',
              detail: 'Removes your login, answers and key',
              trailing: AppButton(
                label: SettingsConstants.clearData,
                isDangerous: true,
                onTap: () => _clearData(context, ref),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
