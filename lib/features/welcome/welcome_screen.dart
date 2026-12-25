import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../config/app_config.dart';
import '../../design/design.dart';
import '../../navigation/app_routes.dart';
import '../../providers/providers.dart';
import '../app_feedback.dart';
import '../edge_fade.dart';
import '../feedback_constants.dart';
import '../focus_blur.dart';
import '../tap_chip.dart';
import 'blur_in_text.dart';
import 'video_reference.dart';
import 'welcome_composer.dart';
import 'welcome_constants.dart';

class WelcomeScreen extends ConsumerStatefulWidget {
  const WelcomeScreen({super.key});

  @override
  ConsumerState<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends ConsumerState<WelcomeScreen>
    with TickerProviderStateMixin {
  late final AnimationController _entrance = AnimationController(
    vsync: this,
    duration: AppMotion.entrance,
  );

  /// Runs forward when the editor opens and back when it closes.
  late final AnimationController _leaving = AnimationController(
    vsync: this,
    duration: AppMotion.standard,
  );
  final _promptField = TextEditingController();
  late final Timer _breathTimer;
  int _breath = 0;
  VideoReference? _reference;
  bool _isPicking = false;
  late VideoKind? _videoKind = ref.read(userProvider)?.videoKind;

  @override
  void initState() {
    super.initState();
    _breathTimer = Timer.periodic(AppMotion.breath, (_) => _breathe());
  }

  /// Rests while another screen covers this one, or with less motion.
  void _breathe() {
    final isCovered = !(ModalRoute.of(context)?.isCurrent ?? true);
    if (isCovered || MediaQuery.disableAnimationsOf(context)) return;
    setState(() => _breath++);
  }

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
    _breathTimer.cancel();
    _entrance.dispose();
    _leaving.dispose();
    _promptField.dispose();
    super.dispose();
  }

  Future<void> _pickVideo() async {
    setState(() => _isPicking = true);
    try {
      final videoPath = await ref.read(videoPickerProvider).pickFromGallery();
      if (!mounted || videoPath == null) return;
      unawaited(_openEditor(videoPath));
    } on PlatformException {
      if (!mounted) return;
      showMessage(context, FeedbackConstants.galleryFailed);
    } finally {
      if (mounted) setState(() => _isPicking = false);
    }
  }

  Future<void> _openEditor(String videoPath) async {
    FocusScope.of(context).unfocus();
    if (!MediaQuery.disableAnimationsOf(context)) _leaving.forward();
    await context.push(
      AppRoutes.editorFor(videoPath, prompt: _promptField.text.trim()),
    );
    if (!mounted) return;
    _promptField.clear();
    setState(() => _reference = null);
    _leaving.reverse();
  }

  void _pickKind(VideoKind videoKind, String prompt) {
    HapticFeedback.selectionClick();
    if (videoKind != _videoKind) {
      setState(() => _videoKind = videoKind);
      if (!MediaQuery.disableAnimationsOf(context)) _entrance.forward(from: 0);
    }
    _promptField.value = TextEditingValue(
      text: prompt,
      selection: TextSelection.collapsed(offset: prompt.length),
    );
  }

  String _headline() {
    final name = ref.watch(userProvider)?.name;
    final videoKind = _videoKind;
    if (name == null || videoKind == null) return 'Make your\nfirst cut';
    return 'Let\'s edit your\n${videoKind.noun}, $name';
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: AppColors.editorBackground,
        extendBodyBehindAppBar: true,
        appBar: AppBar(
          // Stays clear when the page scrolls under it.
          scrolledUnderElevation: 0,
          actions: [
            IconButton(
              tooltip: 'Settings',
              onPressed: () => context.push(AppRoutes.settings),
              icon: const Icon(Icons.settings_outlined),
            ),
          ],
        ),
        body: AnimatedContainer(
          duration: AppMotion.of(context, AppMotion.breath ~/ 2),
          curve: Curves.easeInOut,
          decoration: BoxDecoration(
            gradient: RadialGradient(
              center: Alignment.topCenter,
              radius: AppSizes.homeGlowRadius,
              colors: [
                _breath.isEven ? AppColors.homeGlow : AppColors.homeGlowBright,
                AppColors.editorBackground,
              ],
            ),
          ),
          child: SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) => SingleChildScrollView(
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: constraints.maxHeight),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: AppSpacing.large,
                    ),
                    child: Center(child: _start()),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _start() {
    return Column(
      children: [
        _leavingBlur(_introduction()),
        const SizedBox(height: AppSpacing.large),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.medium),
          child: WelcomeComposer(
            field: _promptField,
            breath: _breath,
            reference: _reference,
            onReferenceChanged: (reference) =>
                setState(() => _reference = reference),
            isPicking: _isPicking,
            onPick: _pickVideo,
          ),
        ),
        const SizedBox(height: AppSpacing.small),
        _leavingBlur(_kindChips()),
      ],
    );
  }

  Widget _introduction() {
    final maxMinutes = AppConfig.instance.maxVideoLength.inMinutes;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.large),
      child: Column(
        children: [
          BlurInText(
            _headline(),
            animation: _entrance,
            style: AppTypography.title,
          ),
          const SizedBox(height: AppSpacing.medium),
          Text(
            'Any video, up to $maxMinutes minutes.',
            style: Theme.of(context).textTheme.bodyLarge,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _kindChips() {
    final prompts = WelcomeConstants.promptByKind.entries;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.medium),
      child: EdgeFade(
        child: Row(
          spacing: AppSpacing.small,
          children: [
            for (final (index, MapEntry(key: videoKind, value: prompt))
                in prompts.indexed)
              FocusIn(
                order: index / prompts.length,
                child: TapChip(
                  label: videoKind.label,
                  onTap: () => _pickKind(videoKind, prompt),
                ),
              ),
          ],
        ),
      ),
    );
  }

  /// Takes its child away while the composer grows into the editor.
  Widget _leavingBlur(Widget child) {
    return AnimatedBuilder(
      animation: _leaving,
      builder: (context, child) =>
          FocusBlur(amount: _leaving.value, child: child!),
      child: child,
    );
  }
}
