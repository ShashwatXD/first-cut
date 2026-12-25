import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../design/design.dart';
import '../../providers/providers.dart';
import '../../widgets/widgets.dart';
import 'settings_widgets.dart';

class ProfileSection extends ConsumerWidget {
  const ProfileSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(userProvider);
    return SettingsSection(
      title: 'Profile',
      detail: 'Your name and what First Cut can use.',
      children: [
        if (user != null) ...[
          SettingsGroup(
            children: [
              AppRow(
                leading: UserAvatar(name: user.name),
                title: user.name,
                detail: user.role?.label,
                trailing: AppButton(
                  label: 'Edit',
                  onTap: () => showComingSoon(context),
                ),
              ),
            ],
          ),
        ],
        const _GeminiGroup(),
      ],
    );
  }
}

class _GeminiGroup extends ConsumerStatefulWidget {
  const _GeminiGroup();

  @override
  ConsumerState<_GeminiGroup> createState() => _GeminiGroupState();
}

class _GeminiGroupState extends ConsumerState<_GeminiGroup> {
  final _keyField = TextEditingController();
  bool _isReplacing = false;

  @override
  void dispose() {
    _keyField.dispose();
    super.dispose();
  }

  Future<void> _saveKey() async {
    final apiKey = _keyField.text.trim();
    if (apiKey.isEmpty) return;
    final isSaved = await runAndReport(
      context,
      () => ref.read(geminiKeyProvider.notifier).save(apiKey),
      doneMessage: 'Key saved',
    );
    if (!mounted || !isSaved) return;
    _keyField.clear();
    setState(() => _isReplacing = false);
  }

  Future<void> _removeKey() => runAndReport(
    context,
    ref.read(geminiKeyProvider.notifier).remove,
    doneMessage: 'Key removed',
  );

  @override
  Widget build(BuildContext context) {
    final hasKey = ref.watch(geminiKeyProvider).value != null;
    return SettingsGroup(
      heading: 'Connected',
      children: [
        AppRow(
          leading: const Icon(AppIcons.sparkle, color: AppColors.textPrimary),
          title: 'Gemini',
          detail: hasKey ? 'Key saved on this phone' : 'Not connected',
          trailing: hasKey
              ? const Icon(AppIcons.checkCircle, color: AppColors.selection)
              : null,
        ),
        SettleSize(
          duration: AppMotion.standard,
          child: hasKey && !_isReplacing ? _keyActions() : _keyForm(),
        ),
      ],
    );
  }

  Widget _keyActions() {
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.medium),
      child: Row(
        spacing: AppSpacing.small,
        children: [
          AppButton(
            label: 'Replace key',
            onTap: () => setState(() => _isReplacing = true),
          ),
          AppButton(label: 'Remove key', isDangerous: true, onTap: _removeKey),
        ],
      ),
    );
  }

  Widget _keyForm() {
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.medium),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: AppSpacing.medium,
        children: [
          Text(
            'Lets you trim by describing the part you want. You can create a '
            'key in Google AI Studio.',
            style: textTheme.labelMedium,
          ),
          AppTextField(
            controller: _keyField,
            hint: 'Gemini API key',
            isSecret: true,
            onSubmitted: _saveKey,
          ),
          AppButton(label: 'Save key', isMain: true, onTap: _saveKey),
        ],
      ),
    );
  }
}
