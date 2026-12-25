import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../design/design.dart';
import '../../providers/providers.dart';
import '../app_feedback.dart';
import '../app_text_field.dart';
import '../settle_size.dart';
import '../small_button.dart';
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
              SettingsRow(
                leading: _Avatar(name: user.name),
                title: user.name,
                detail: user.role?.label,
                trailing: SmallButton(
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

class _Avatar extends StatelessWidget {
  const _Avatar({required this.name});

  final String name;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: AppSizes.avatar,
      height: AppSizes.avatar,
      alignment: Alignment.center,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.selection, AppColors.avatarEnd],
        ),
      ),
      child: ExcludeSemantics(
        child: Text(
          name.characters.first.toUpperCase(),
          style: AppTypography.title.copyWith(color: AppColors.onSelection),
        ),
      ),
    );
  }
}

/// Adds, replaces or removes the user's Gemini key.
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
        SettingsRow(
          leading: const Icon(
            Icons.auto_awesome_outlined,
            color: AppColors.textPrimary,
          ),
          title: 'Gemini',
          detail: hasKey ? 'Key saved on this phone' : 'Not connected',
          trailing: hasKey
              ? const Icon(Icons.check_circle, color: AppColors.selection)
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
          SmallButton(
            label: 'Replace key',
            onTap: () => setState(() => _isReplacing = true),
          ),
          SmallButton(
            label: 'Remove key',
            isDangerous: true,
            onTap: _removeKey,
          ),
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
          SmallButton(label: 'Save key', isMain: true, onTap: _saveKey),
        ],
      ),
    );
  }
}
