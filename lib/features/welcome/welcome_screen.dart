import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../design/design.dart';
import '../../navigation/app_routes.dart';
import '../../providers/providers.dart';

class WelcomeScreen extends ConsumerStatefulWidget {
  const WelcomeScreen({super.key});

  @override
  ConsumerState<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends ConsumerState<WelcomeScreen> {
  bool _isPicking = false;

  Future<void> _pickVideo() async {
    setState(() => _isPicking = true);
    try {
      final videoPath = await ref.read(videoPickerProvider).pickFromGallery();
      if (!mounted || videoPath == null) return;
      context.push(AppRoutes.editorFor(videoPath));
    } on PlatformException {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open your videos. Try again.')),
      );
    } finally {
      if (mounted) setState(() => _isPicking = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.large),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Spacer(),
              Text('Make your first cut.', style: textTheme.headlineLarge),
              const SizedBox(height: AppSpacing.medium),
              Text(
                'Pick a video and keep only the good part.',
                style: textTheme.bodyLarge,
              ),
              const SizedBox(height: AppSpacing.extraLarge),
              FilledButton(
                onPressed: _isPicking ? null : _pickVideo,
                child: Text(_isPicking ? 'Opening...' : 'Pick a video'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
