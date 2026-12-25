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
import '../../widgets/widgets.dart';
import 'answer_card.dart';
import 'export_card.dart';
import 'prompt_composer.dart';
import 'prompt_error_card.dart';
import 'prompt_errors.dart';
import 'prompt_progress.dart';
import 'shimmer.dart';
import 'thumbnail_maker.dart';
import 'time_text.dart';
import 'trim_timeline.dart';

class EditorScreen extends ConsumerWidget {
  const EditorScreen({super.key, required this.videoPath, this.prompt = ''});

  final String videoPath;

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
  String? _lastPrompt;
  PromptError? _promptError;
  bool _hasSuggestion = false;

  TrimSuggestionController get _suggestion =>
      ref.read(trimSuggestionProvider(widget.videoPath).notifier);

  bool get _isWorking =>
      ref.read(trimSuggestionProvider(widget.videoPath)).isWorking;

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

  Future<void> _sendWaitingPrompt() async {
    final hasKey = await ref.read(geminiKeyProvider.future) != null;
    if (!mounted) return;
    if (hasKey) return _sendPrompt();
    setState(
      () => _promptError = promptErrorOf(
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
      _openSettings();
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
      _lastPrompt = text;
      _sentPrompt = (text: text, from: from);
    });
    unawaited(_suggestion.suggest(text));
  }

  void _finishCut(Timeline timeline) {
    ref.read(editorControllerProvider(widget.videoPath).notifier).finish();
    _export(timeline);
  }

  void _export(Timeline timeline) =>
      ref.read(exportProvider(widget.videoPath).notifier).start(timeline);

  void _stopExport() {
    HapticFeedback.selectionClick();
    ref.read(exportProvider(widget.videoPath).notifier).cancel();
    ref.read(editorControllerProvider(widget.videoPath).notifier).reopen();
  }

  void _retryPrompt() {
    if (_promptField.text.trim().isEmpty) {
      _promptField.text = _lastPrompt ?? '';
    }
    _sendPrompt();
  }

  void _sendSuggestion(String suggestion) {
    _promptField.text = suggestion;
    _sendPrompt();
  }

  void _stopPrompt() {
    HapticFeedback.selectionClick();
    _suggestion.cancel();
    _promptField.text = _sentPrompt?.text ?? '';
    setState(() => _sentPrompt = null);
  }

  void _openSettings() {
    if (widget.state != null) {
      ref.read(editorControllerProvider(widget.videoPath).notifier).pause();
    }
    context.push(AppRoutes.settings);
  }

  Rect? _composerRect() {
    final composer = _composerKey.currentContext?.findRenderObject();
    final editor = context.findRenderObject();
    if (composer is! RenderBox || editor is! RenderBox) return null;
    return composer.localToGlobal(Offset.zero, ancestor: editor) &
        composer.size;
  }

  void _onStatus(PromptStatus? previous, PromptStatus next) {
    if (previous?.phase == next.phase) return;
    if (next.phase == PromptPhase.failed) {
      return _failPrompt(
        next.error ?? const ApiException(ApiFailure.badResponse),
      );
    }
    if (next.phase != PromptPhase.done) return;

    HapticFeedback.mediumImpact();
    setState(() => _hasSuggestion = true);
    _resultTimer = Timer(
      AppMotion.resultHold,
      () => setState(() => _sentPrompt = null),
    );
  }

  void _failPrompt(Object error) {
    _promptField.text = _sentPrompt?.text ?? '';
    setState(() {
      _promptError = promptErrorOf(error);
      _sentPrompt = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final videoPath = widget.videoPath;
    final state = widget.state;
    final controller = ref.read(editorControllerProvider(videoPath).notifier);
    final suggestionProvider = trimSuggestionProvider(videoPath);
    ref.listen(suggestionProvider, _onStatus);
    final status = ref.watch(suggestionProvider);
    final isWorking = status.isWorking;
    final exportStatus = ref.watch(exportProvider(videoPath));
    final sentPrompt = _sentPrompt;
    final answer = status.answer;
    // A change by hand or an undo makes the answer out of date.
    final isAnswerShown =
        answer != null && sentPrompt == null && answer.edit == state?.edit;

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
                                status: status,
                                result: state == null
                                    ? ''
                                    : _describeCut(state.edit),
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
                  ? _CutResult(
                      videoPath: videoPath,
                      trim: state.timeline,
                      export: ExportCard(
                        status: exportStatus,
                        length: _seconds(state.timeline.length),
                        onRetry: () => _export(state.timeline),
                        onStop: _stopExport,
                        onOpenSettings: _openSettings,
                      ),
                      isExporting: exportStatus is ExportRunning,
                      onOpenSettings: _openSettings,
                    )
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
                        onStop: _stopPrompt,
                      ),
                      answer: isAnswerShown
                          ? AnswerCard(
                              result: _describeCut(answer.edit),
                              answer: answer,
                              onSuggestion: _sendSuggestion,
                            )
                          : null,
                      error: isWorking ? null : _promptError,
                      onRetry: _retryPrompt,
                      onOpenSettings: _openSettings,
                      isCompact: widget.isKeyboardOpen,
                      onCut: state == null || isWorking
                          ? null
                          : () => _finishCut(state.timeline),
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
}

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
    final trim = state.timeline;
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
    required this.answer,
    required this.error,
    required this.onRetry,
    required this.onOpenSettings,
    required this.isCompact,
    required this.onCut,
  });

  final Widget composer;
  final Widget? answer;
  final PromptError? error;
  final VoidCallback onRetry;
  final VoidCallback onOpenSettings;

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
    final answer = isCompact || this.error != null ? null : this.answer;
    final isFirstCutDone =
        PreferenceUtils.get<bool>(PreferenceKeys.isFirstCutDone) ?? false;
    return Column(
      children: [
        if (answer != null) ...[
          answer,
          const SizedBox(height: AppSpacing.small),
        ] else if (!isFirstCutDone && !isCompact && error == null) ...[
          Text(
            'Drag the edges, or describe the part to keep.',
            style: Theme.of(context).textTheme.bodyLarge,
          ),
          const SizedBox(height: AppSpacing.medium),
        ],
        if (error != null) ...[
          PromptErrorCard(
            error: error,
            onRetry: onRetry,
            onOpenSettings: onOpenSettings,
          ),
          const SizedBox(height: AppSpacing.small),
        ],
        composer,
        if (!isCompact) ...[
          const SizedBox(height: AppSpacing.small),
          AppButton.wide(
            label: 'Cut',
            onTap: onCut == null ? null : () => _cut(onCut),
          ),
        ],
      ],
    );
  }
}

class _CutResult extends StatelessWidget {
  const _CutResult({
    required this.videoPath,
    required this.trim,
    required this.export,
    required this.isExporting,
    required this.onOpenSettings,
  });

  final String videoPath;
  final Timeline trim;
  final Widget export;
  final bool isExporting;
  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          'That is your first cut.',
          style: Theme.of(context).textTheme.headlineLarge,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: AppSpacing.small),
        export,
        if (!isExporting) ...[
          const SizedBox(height: AppSpacing.small),
          ThumbnailMaker(
            videoPath: videoPath,
            timeline: trim,
            onOpenSettings: onOpenSettings,
          ),
          const SizedBox(height: AppSpacing.small),
          AppButton(
            label: 'Pick another video',
            onTap: () => context.go(AppRoutes.welcome),
          ),
        ],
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
        AppButton.wide(
          label: 'Back',
          onTap: () => context.go(AppRoutes.welcome),
        ),
      ],
    );
  }
}

String _seconds(Duration duration) =>
    '${(duration.inMilliseconds / 1000).toStringAsFixed(1)}s';

String _describeCut(VideoEdit edit) {
  final timeline = edit.timeline;
  final parts = timeline.parts;
  final kept = parts.length == 1
      ? 'Kept ${clockTime(timeline.start)} to ${clockTime(timeline.end)}'
      : 'Kept ${parts.length} parts, ${clockTime(timeline.length)} in total';
  return kept;
}
