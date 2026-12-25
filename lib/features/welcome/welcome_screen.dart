import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../design/design.dart';
import '../../navigation/app_routes.dart';
import '../../providers/providers.dart';
import '../footage_frame.dart';
import '../press_scale.dart';
import 'blur_in_text.dart';

class WelcomeScreen extends ConsumerStatefulWidget {
  const WelcomeScreen({super.key});

  @override
  ConsumerState<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends ConsumerState<WelcomeScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _entrance = AnimationController(
    vsync: this,
    duration: AppMotion.entrance,
  );
  bool _isPicking = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _entrance.value = 1;
    } else if (_entrance.isDismissed) {
      _entrance.forward();
    }
  }

  @override
  void dispose() {
    _entrance.dispose();
    super.dispose();
  }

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
    return AnnotatedRegion(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        appBar: AppBar(
          actions: [
            IconButton(
              tooltip: 'Settings',
              onPressed: () => context.push(AppRoutes.settings),
              icon: const Icon(Icons.settings_outlined),
            ),
          ],
        ),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.large),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Spacer(),
                BlurInText(
                  'Make your\nfirst cut.',
                  animation: _entrance,
                  style: AppTypography.display,
                ),
                const SizedBox(height: AppSpacing.medium),
                Text(
                  'Pick a video and keep only the good part.',
                  style: textTheme.bodyLarge,
                  textAlign: TextAlign.center,
                ),
                const Spacer(),
                // Only moves, never fades, so it can be used from the start.
                AnimatedBuilder(
                  animation: _entrance,
                  builder: (context, child) => Transform.translate(
                    offset: Offset(
                      0,
                      AppMotion.entranceOffset *
                          (1 - AppMotion.settle.transform(_entrance.value)),
                    ),
                    child: child,
                  ),
                  child: _FootageCard(
                    isPicking: _isPicking,
                    onPick: _pickVideo,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _FootageCard extends StatelessWidget {
  const _FootageCard({required this.isPicking, required this.onPick});

  final bool isPicking;
  final VoidCallback onPick;

  @override
  Widget build(BuildContext context) {
    final onTap = isPicking ? null : onPick;
    return PressScale(
      child: FootageFrame(
        child: InkWell(
          onTap: onTap,
          // The button below says the same thing to a screen reader.
          excludeFromSemantics: true,
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.medium),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    const _AddTile(),
                    const SizedBox(width: AppSpacing.medium),
                    Expanded(
                      child: Text(
                        'Start with your footage',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.large),
                FilledButton(
                  onPressed: onTap,
                  child: Text(isPicking ? 'Opening...' : 'Pick a video'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AddTile extends StatelessWidget {
  const _AddTile();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: AppSizes.iconTile,
      height: AppSizes.iconTile,
      decoration: BoxDecoration(
        color: AppColors.surfaceRaised,
        borderRadius: BorderRadius.circular(AppSizes.radius),
      ),
      child: const Icon(Icons.add, color: AppColors.textPrimary),
    );
  }
}
