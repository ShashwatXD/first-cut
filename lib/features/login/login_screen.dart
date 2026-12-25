import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../design/design.dart';
import '../../providers/providers.dart';
import '../app_text_field.dart';
import '../bottom_glow.dart';
import '../focus_blur.dart';
import '../press_scale.dart';
import 'login_constants.dart';

/// Asks only for a name. The router moves on when the user is saved.
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _nameField = TextEditingController();

  @override
  void dispose() {
    _nameField.dispose();
    super.dispose();
  }

  Future<void> _logIn() async {
    final name = _nameField.text.trim();
    if (name.isEmpty) return;
    FocusScope.of(context).unfocus();
    await ref.read(userProvider.notifier).logIn(name);
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return AnnotatedRegion(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        body: Stack(
          children: [
            const Positioned.fill(child: BottomGlow()),
            SafeArea(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(AppSpacing.large),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      FocusIn(
                        order: 0,
                        child: Text(
                          'First Cut',
                          style: textTheme.bodyLarge,
                          textAlign: TextAlign.center,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.small),
                      FocusIn(
                        order: 0.3,
                        child: Text(
                          'What should\nwe call you?',
                          style: textTheme.headlineLarge,
                          textAlign: TextAlign.center,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.large),
                      FocusIn(order: 0.6, child: _nameInput()),
                      const SizedBox(height: AppSpacing.medium),
                      FocusIn(order: 1, child: _continueButton()),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _nameInput() {
    return AppTextField(
      controller: _nameField,
      hint: 'Your name',
      maxLength: LoginConstants.maxNameLength,
      textCapitalization: TextCapitalization.words,
      autofillHints: const [AutofillHints.givenName],
      onSubmitted: _logIn,
    );
  }

  Widget _continueButton() {
    return ValueListenableBuilder(
      valueListenable: _nameField,
      builder: (context, name, _) => PressScale(
        child: FilledButton(
          onPressed: name.text.trim().isEmpty ? null : _logIn,
          child: const Text('Continue'),
        ),
      ),
    );
  }
}
