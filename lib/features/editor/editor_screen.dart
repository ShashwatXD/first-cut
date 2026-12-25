import 'dart:async';
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:video_player/video_player.dart';

import '../../api/api_exception.dart';
import '../../config/app_config.dart';
import '../../design/design.dart';
import '../../navigation/app_routes.dart';
import '../../providers/providers.dart';
import '../../storage/preference_utils.dart';
import '../footage_frame.dart';
import '../press_scale.dart';
import '../settle_size.dart';
import 'prompt_composer.dart';
import 'prompt_errors.dart';
import 'prompt_progress.dart';
import 'shimmer.dart';
import 'trim_timeline.dart';

class EditorScreen extends ConsumerWidget {
  const EditorScreen({super.key, required this.videoPath, this.prompt = ''});

  final String videoPath;

  /// Written before the video was picked. Sent when the frames are ready.
  final String prompt;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final editor = ref.watch(editorControllerProvider(videoPath));
    return Scaffold(
      backgroundColor: AppColors.editorBackground,
      appBar: AppBar(),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.medium),
          child: switch (editor) {
            AsyncError(:final error) => _EditorError(error: error),
            _ => _Editor(
              videoPath: videoPath,
              prompt: prompt,
              state: editor.value,
              isKeyboardOpen: MediaQuery.viewInsetsOf(context).bottom > 0,
            ),
          },
        ),
      ),
    );
  }
}

/// Shows its full layout at once and fills it in when [state] is ready.
class _Editor extends ConsumerStatefulWidget {
  const _Editor({
    required this.videoPath,
    required this.prompt,
    required this.state,
    required this.isKeyboardOpen,
  });

  final String videoPath;
  final String prompt;
  final EditorState? state;
  final bool isKeyboardOpen;

  @override
  ConsumerState<_Editor> createState() => _EditorViewState();
}

class _EditorViewState extends ConsumerState<_Editor> {
  late final _promptField = TextEditingController(text: widget.prompt);
  final _composerKey = GlobalKey();
  Animation<double>? _pageEntrance;
  Timer? _resultTimer;
  ({String text, Rect from})? _sentPrompt;
  PromptPhase _phase = PromptPhase.reading;
  String? _promptError;
  bool _hasSuggestion = false;

  bool get _isWorking => _sentPrompt != null && _phase != PromptPhase.done;

  @override
  void initState() {
    super.initState();
    if (widget.prompt.isEmpty) return;
    WidgetsBinding.instance.addPostFrameCallback((_) => _waitForPage());
  }

  @override
  void dispose() {
    _pageEntrance?.removeStatusListener(_onPageStatus);
    _resultTimer?.cancel();
    _promptField.dispose();
    super.dispose();
  }

  /// The footage card covers the bubble until the page has settled.
  void _waitForPage() {
    if (!mounted) return;
    final entrance = ModalRoute.of(context)?.animation;
    if (entrance == null || entrance.isCompleted) {
      _sendWaitingPrompt();
    } else {
      _pageEntrance = entrance..addStatusListener(_onPageStatus);
    }
  }

  void _onPageStatus(AnimationStatus status) {
    if (!status.isCompleted) return;
    _pageEntrance?.removeStatusListener(_onPageStatus);
    _pageEntrance = null;
    _sendWaitingPrompt();
  }

  /// Shows a message instead of opening Settings when no key is saved, because
  /// the user did not tap anything here.
  Future<void> _sendWaitingPrompt() async {
    final hasKey = await ref.read(geminiKeyProvider.future) != null;
    if (!mounted) return;
    if (hasKey) return _sendPrompt();
    setState(
      () => _promptError = promptErrorMessage(
        const ApiException(ApiFailure.missingKey),
      ),
    );
  }

  Future<void> _sendPrompt() async {
    final text = _promptField.text.trim();
    if (text.isEmpty || _isWorking) return;

    final hasKey = await ref.read(geminiKeyProvider.future) != null;
    if (!mounted || _isWorking) return;
    if (!hasKey) {
      // The prompt stays in the field for when the user comes back.
      if (widget.state != null) {
        ref.read(editorControllerProvider(widget.videoPath).notifier).pause();
      }
      context.push(AppRoutes.settings);
      return;
    }

    final from = _composerRect();
    if (from == null) return;
    FocusScope.of(context).unfocus();
    HapticFeedback.selectionClick();
    _resultTimer?.cancel();
    _promptField.clear();
    setState(() {
      _promptError = null;
      _phase = PromptPhase.reading;
      _sentPrompt = (text: text, from: from);
    });
  }

  Rect? _composerRect() {
    final composer = _composerKey.currentContext?.findRenderObject();
    final editor = context.findRenderObject();
    if (composer is! RenderBox || editor is! RenderBox) return null;
    return composer.localToGlobal(Offset.zero, ancestor: editor) &
        composer.size;
  }

  /// Moves from reading to finding when the last frame is in.
  void _onFrames(AsyncValue<List<Uint8List?>> frames) {
    final sentPrompt = _sentPrompt;
    if (!mounted || sentPrompt == null || _phase != PromptPhase.reading) return;
    if (frames.error case final error?) return _failPrompt(error);
    if (!_areComplete(frames.value)) return;
    setState(() => _phase = PromptPhase.finding);
    unawaited(
      ref
          .read(trimSuggestionProvider(widget.videoPath).notifier)
          .suggest(sentPrompt.text),
    );
  }

  bool _areComplete(List<Uint8List?>? frames) =>
      frames?.length == AppConfig.instance.timelineFrameCount;

  void _onSuggestion(AsyncValue<void>? previous, AsyncValue<void> next) {
    if (_phase != PromptPhase.finding || next.isLoading) return;
    if (next case AsyncError(:final error)) return _failPrompt(error);

    HapticFeedback.mediumImpact();
    setState(() {
      _phase = PromptPhase.done;
      _hasSuggestion = true;
    });
    _resultTimer = Timer(
      AppMotion.resultHold,
      () => setState(() => _sentPrompt = null),
    );
  }

  void _failPrompt(Object error) {
    _promptField.text = _sentPrompt?.text ?? '';
    setState(() {
      _promptError = promptErrorMessage(error);
      _sentPrompt = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final videoPath = widget.videoPath;
    final state = widget.state;
    final controller = ref.read(editorControllerProvider(videoPath).notifier);
    final suggestionProvider = trimSuggestionProvider(videoPath);
    ref.listen(suggestionProvider, _onSuggestion);
    ref.watch(suggestionProvider);
    final frames = _watchFrames();
    if (_sentPrompt != null && _phase == PromptPhase.reading) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _onFrames(frames));
    }
    final isWorking = _isWorking;
    final sentPrompt = _sentPrompt;

    return Stack(
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: FootageFrame(
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    _WorkBlur(
                      isBlurred: sentPrompt != null,
                      child: _Fade(
                        child: state == null
                            ? null
                            : _Preview(
                                video: state.video,
                                onTap: controller.togglePlayback,
                              ),
                      ),
                    ),
                    IgnorePointer(
                      child: _Fade(
                        child: sentPrompt == null
                            ? null
                            : PromptSteps(
                                phase: _phase,
                                readFrames: frames.value?.length ?? 0,
                                totalFrames:
                                    AppConfig.instance.timelineFrameCount,
                                result: state == null
                                    ? ''
                                    : 'Kept ${_seconds(state.trim.start)} to '
                                          '${_seconds(state.trim.end)}',
                              ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.large),
            if (state == null)
              const _TimelinePlaceholder()
            else
              // A late answer must not replace a trim made by hand.
              IgnorePointer(
                ignoring: isWorking,
                child: _Timeline(
                  videoPath: videoPath,
                  state: state,
                  controller: controller,
                ),
              ),
            const SizedBox(height: AppSpacing.medium),
            SettleSize(
              duration: AppMotion.cut,
              child: state != null && state.isFinished
                  ? _CutResult(trim: state.trim)
                  : _CutAction(
                      composer: PromptComposer(
                        key: _composerKey,
                        field: _promptField,
                        hint: isWorking
                            ? 'Finding it...'
                            : _hasSuggestion
                            ? 'Ask for a change'
                            : 'Which part should stay?',
                        isWorking: isWorking,
                        onSend: _sendPrompt,
                      ),
                      error: _promptError,
                      isCompact: widget.isKeyboardOpen,
                      onCut: state == null || isWorking
                          ? null
                          : controller.finish,
                    ),
            ),
          ],
        ),
        Positioned.fill(
          child: IgnorePointer(
            child: _Fade(
              appearsAtOnce: true,
              child: sentPrompt == null
                  ? null
                  : PromptBubble(
                      prompt: sentPrompt.text,
                      from: sentPrompt.from,
                    ),
            ),
          ),
        ),
      ],
    );
  }

  AsyncValue<List<Uint8List?>> _watchFrames() {
    final trim = widget.state?.trim;
    if (trim == null) return const AsyncLoading();
    return ref.watch(
      timelineFramesProvider((
        videoPath: widget.videoPath,
        videoLength: trim.videoLength,
      )),
    );
  }
}

/// Keeps the preview out of focus while a prompt is worked on.
class _WorkBlur extends StatelessWidget {
  const _WorkBlur({required this.isBlurred, required this.child});

  final bool isBlurred;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder(
      tween: Tween<double>(end: isBlurred ? AppMotion.previewBlur : 0),
      duration: AppMotion.of(context, AppMotion.cut),
      curve: Curves.easeOut,
      builder: (context, blur, child) => ImageFiltered(
        enabled: blur > 0,
        imageFilter: ImageFilter.blur(
          sigmaX: blur,
          sigmaY: blur,
          tileMode: TileMode.decal,
        ),
        child: child,
      ),
      child: child,
    );
  }
}

/// Fades its child in, and out again when it becomes null.
class _Fade extends StatelessWidget {
  const _Fade({required this.child, this.appearsAtOnce = false});

  final Widget? child;
  final bool appearsAtOnce;

  @override
  Widget build(BuildContext context) {
    final duration = AppMotion.of(context, AppMotion.standard);
    return AnimatedSwitcher(
      duration: appearsAtOnce ? Duration.zero : duration,
      reverseDuration: duration,
      layoutBuilder: (current, previous) =>
          Stack(fit: StackFit.expand, children: [...previous, ?current]),
      child: child,
    );
  }
}

class _Preview extends StatelessWidget {
  const _Preview({required this.video, required this.onTap});

  final VideoPlayerController video;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Center(
        child: AspectRatio(
          aspectRatio: video.value.aspectRatio,
          child: VideoPlayer(video),
        ),
      ),
    );
  }
}

class _Timeline extends ConsumerWidget {
  const _Timeline({
    required this.videoPath,
    required this.state,
    required this.controller,
  });

  final String videoPath;
  final EditorState state;
  final EditorController controller;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final trim = state.trim;
    final isFinished = state.isFinished;
    final frames = ref.watch(
      timelineFramesProvider((
        videoPath: videoPath,
        videoLength: trim.videoLength,
      )),
    );
    return Column(
      children: [
        TrimTimeline(
          video: state.video,
          trim: trim,
          frames: frames.value ?? const [],
          isCut: isFinished,
          onDragStart: controller.startDrag,
          onStartMoved: controller.moveStart,
          onEndMoved: controller.moveEnd,
          onDragEnd: controller.endDrag,
        ),
        const SizedBox(height: AppSpacing.small),
        _TimeLabels(
          start: isFinished ? Duration.zero : trim.start,
          end: isFinished ? trim.length : trim.end,
        ),
      ],
    );
  }
}

class _TimelinePlaceholder extends StatelessWidget {
  const _TimelinePlaceholder();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          height: AppSizes.timelineHeight,
          margin: const EdgeInsets.symmetric(
            horizontal: AppSizes.trimHandleWidth,
          ),
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppSizes.radius),
          ),
          child: const Shimmer(),
        ),
        const SizedBox(height: AppSpacing.small),
        const _TimeLabels(),
      ],
    );
  }
}

/// Empty until the times are known, but always the same height.
class _TimeLabels extends StatelessWidget {
  const _TimeLabels({this.start, this.end});

  final Duration? start;
  final Duration? end;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.labelMedium;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        for (final time in [start, end])
          Text(time == null ? '' : _seconds(time), style: style),
      ],
    );
  }
}

class _CutAction extends StatelessWidget {
  const _CutAction({
    required this.composer,
    required this.error,
    required this.isCompact,
    required this.onCut,
  });

  final Widget composer;
  final String? error;

  /// Leaves only the composer, to make room for the keyboard.
  final bool isCompact;
  final VoidCallback? onCut;

  void _cut(VoidCallback onCut) {
    HapticFeedback.heavyImpact();
    onCut();
  }

  @override
  Widget build(BuildContext context) {
    final onCut = this.onCut;
    final error = this.error;
    final isFirstCutDone =
        PreferenceUtils.get<bool>(PreferenceKeys.isFirstCutDone) ?? false;
    return Column(
      children: [
        if (!isFirstCutDone && !isCompact) ...[
          Text(
            'Drag the edges, or describe the part to keep.',
            style: Theme.of(context).textTheme.bodyLarge,
          ),
          const SizedBox(height: AppSpacing.medium),
        ],
        composer,
        if (error != null) ...[
          const SizedBox(height: AppSpacing.small),
          Text(error, style: Theme.of(context).textTheme.bodyLarge),
        ],
        if (!isCompact) ...[
          const SizedBox(height: AppSpacing.small),
          PressScale(
            child: FilledButton(
              onPressed: onCut == null ? null : () => _cut(onCut),
              child: const Text('Cut'),
            ),
          ),
        ],
      ],
    );
  }
}

class _CutResult extends StatelessWidget {
  const _CutResult({required this.trim});

  final TrimRange trim;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      children: [
        Text(
          'That is your first cut.',
          style: textTheme.headlineLarge,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: AppSpacing.small),
        Text(
          'You kept ${_seconds(trim.length)} of '
          '${_seconds(trim.videoLength)}.',
          style: textTheme.bodyLarge,
        ),
        const SizedBox(height: AppSpacing.large),
        PressScale(
          child: FilledButton(
            onPressed: () => context.go(AppRoutes.welcome),
            child: const Text('Pick another video'),
          ),
        ),
      ],
    );
  }
}

class _EditorError extends StatelessWidget {
  const _EditorError({required this.error});

  final Object error;

  @override
  Widget build(BuildContext context) {
    final maxMinutes = AppConfig.instance.maxVideoLength.inMinutes;
    final message = error is VideoTooLongException
        ? 'This video is too long. Pick one under $maxMinutes minutes.'
        : 'This video could not be opened. Pick another one.';
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(message, style: Theme.of(context).textTheme.bodyLarge),
        const SizedBox(height: AppSpacing.large),
        FilledButton(
          onPressed: () => context.go(AppRoutes.welcome),
          child: const Text('Back'),
        ),
      ],
    );
  }
}

String _seconds(Duration duration) =>
    '${(duration.inMilliseconds / 1000).toStringAsFixed(1)}s';
