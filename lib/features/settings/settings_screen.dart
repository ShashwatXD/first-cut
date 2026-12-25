import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../design/design.dart';
import '../../providers/providers.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  final _keyField = TextEditingController();

  @override
  void dispose() {
    _keyField.dispose();
    super.dispose();
  }

  Future<void> _saveKey() async {
    final apiKey = _keyField.text.trim();
    if (apiKey.isEmpty) return;
    await _run(
      () => ref.read(geminiKeyProvider.notifier).save(apiKey),
      doneMessage: 'Key saved on this phone.',
    );
  }

  Future<void> _removeKey() => _run(
    ref.read(geminiKeyProvider.notifier).remove,
    doneMessage: 'Key removed.',
  );

  Future<void> _run(
    Future<void> Function() action, {
    required String doneMessage,
  }) async {
    var message = doneMessage;
    try {
      await action();
      _keyField.clear();
    } on PlatformException {
      message = 'Secure storage did not work. Try again.';
    }
    if (!mounted) return;
    FocusScope.of(context).unfocus();
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final hasKey = ref.watch(geminiKeyProvider).value != null;
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.large),
          children: [
            Text(
              hasKey
                  ? 'A Gemini key is saved on this phone.'
                  : 'Add your Gemini API key to trim by describing the part '
                        'you want. You can create one in Google AI Studio.',
              style: textTheme.bodyLarge,
            ),
            const SizedBox(height: AppSpacing.medium),
            TextField(
              controller: _keyField,
              obscureText: true,
              autocorrect: false,
              enableSuggestions: false,
              onSubmitted: (_) => _saveKey(),
              decoration: InputDecoration(
                labelText: hasKey ? 'New Gemini API key' : 'Gemini API key',
              ),
            ),
            const SizedBox(height: AppSpacing.large),
            FilledButton(onPressed: _saveKey, child: const Text('Save key')),
            if (hasKey) ...[
              const SizedBox(height: AppSpacing.small),
              TextButton(
                onPressed: _removeKey,
                child: const Text('Remove key'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
