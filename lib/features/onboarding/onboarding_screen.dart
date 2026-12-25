import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../design/design.dart';
import '../../providers/providers.dart';
import '../bottom_glow.dart';
import '../focus_blur.dart';
import 'onboarding_icons.dart';
import 'onboarding_scenes.dart';
import 'question_view.dart';

enum _Question { heardFrom, role, videoKind }

/// Greets the user, then asks three questions one after another.
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  _Question _question = _Question.heardFrom;
  bool _isGreeting = true;
  HeardFrom? _openGroup;
  HeardFrom? _heardFrom;
  UserRole? _role;
  VideoKind? _videoKind;

  /// Ends the greeting, and later moves on after the first answer.
  Timer? _nextTimer;

  bool get _canGoBack => _question != _Question.heardFrom || _openGroup != null;

  @override
  void initState() {
    super.initState();
    _nextTimer = Timer(
      AppMotion.greetingHold,
      () => setState(() => _isGreeting = false),
    );
  }

  @override
  void dispose() {
    _nextTimer?.cancel();
    super.dispose();
  }

  void _pickHeardFrom(HeardFrom source) {
    HapticFeedback.selectionClick();
    _nextTimer?.cancel();
    if (HeardFrom.inGroup(source).isNotEmpty) {
      setState(() {
        _openGroup = source;
        _heardFrom = null;
      });
      return;
    }
    setState(() => _heardFrom = source);
    _nextTimer = Timer(AppMotion.answerHold, () => _show(_Question.role));
  }

  void _pickRole(UserRole role) {
    HapticFeedback.selectionClick();
    setState(() => _role = role);
  }

  void _pickVideoKind(VideoKind videoKind) {
    HapticFeedback.selectionClick();
    setState(() => _videoKind = videoKind);
  }

  void _show(_Question question) => setState(() => _question = question);

  void _goBack() {
    _nextTimer?.cancel();
    if (_question == _Question.heardFrom) {
      setState(() => _openGroup = _heardFrom = null);
    } else {
      _show(_Question.values[_question.index - 1]);
    }
  }

  /// The router opens the home screen when the answers are saved.
  Future<void> _finish() async {
    final heardFrom = _heardFrom;
    final role = _role;
    final videoKind = _videoKind;
    if (heardFrom == null || role == null || videoKind == null) return;
    HapticFeedback.mediumImpact();
    await ref
        .read(userProvider.notifier)
        .finishOnboarding(
          heardFrom: heardFrom,
          role: role,
          videoKind: videoKind,
        );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_canGoBack,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _goBack();
      },
      child: AnnotatedRegion(
        value: SystemUiOverlayStyle.light,
        child: Scaffold(
          extendBodyBehindAppBar: true,
          appBar: AppBar(
            automaticallyImplyLeading: false,
            leading: _canGoBack ? BackButton(onPressed: _goBack) : null,
          ),
          body: Stack(
            children: [
              Positioned.fill(child: BottomGlow(isLit: _isGreeting)),
              SafeArea(
                bottom: false,
                child: Column(
                  children: [
                    Expanded(child: _questionArea()),
                    SizedBox(
                      height: AppSizes.sceneHeight,
                      width: double.infinity,
                      child: _isGreeting ? null : _switcher(_scene()),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _questionArea() {
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minHeight: constraints.maxHeight,
            minWidth: constraints.maxWidth,
          ),
          child: Center(child: _switcher(_questionView())),
        ),
      ),
    );
  }

  /// The old child leaves upwards before the new one comes into focus.
  Widget _switcher(Widget child) {
    return AnimatedSwitcher(
      duration: AppMotion.of(context, AppMotion.entrance),
      switchInCurve: const Interval(0.5, 1, curve: Curves.easeOut),
      switchOutCurve: const Interval(0.5, 1, curve: Curves.easeIn),
      transitionBuilder: (child, animation) => AnimatedBuilder(
        animation: animation,
        builder: (context, child) =>
            FocusBlur(amount: 1 - animation.value, child: child!),
        child: child,
      ),
      child: KeyedSubtree(key: ValueKey(_question), child: child),
    );
  }

  Widget _questionView() {
    final name = ref.watch(userProvider)?.name ?? '';
    return switch (_question) {
      _Question.heardFrom => QuestionView(
        intro: 'Welcome, $name!',
        isIntroOnly: _isGreeting,
        question: 'How did you\nhear about us?',
        options: HeardFrom.inGroup(_openGroup),
        selected: _heardFrom,
        labelOf: (source) => source.label,
        iconOf: (source) => source.icon,
        onPick: _pickHeardFrom,
        footer: AnswerLine(isRunning: _heardFrom != null),
      ),
      _Question.role => QuestionView(
        intro: 'Let\'s make First Cut yours',
        question: 'What best\ndescribes you?',
        options: UserRole.values,
        selected: _role,
        labelOf: (role) => role.label,
        iconOf: (role) => role.icon,
        onPick: _pickRole,
        footer: FilledButton(
          onPressed: _role == null ? null : () => _show(_Question.videoKind),
          child: const Text('Continue'),
        ),
      ),
      _Question.videoKind => QuestionView(
        intro: 'It all comes together, $name',
        question: 'What should we\nmake today?',
        options: VideoKind.values,
        selected: _videoKind,
        labelOf: (videoKind) => videoKind.label,
        iconOf: (videoKind) => videoKind.icon,
        onPick: _pickVideoKind,
        footer: FilledButton(
          onPressed: _videoKind == null ? null : _finish,
          child: const Text('Get started'),
        ),
      ),
    };
  }

  Widget _scene() => switch (_question) {
    _Question.heardFrom => SourceCards(picked: _heardFrom?.group ?? _heardFrom),
    _Question.role => const RecordingClock(),
    _Question.videoKind => FootageCards(videoKind: _videoKind),
  };
}
