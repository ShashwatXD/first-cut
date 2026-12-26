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
import '../../widgets/widgets.dart';
import 'add_clip_modal.dart';
import 'answer_card.dart';
import 'clip_timeline.dart';
import 'edit_panel.dart';
import 'edit_toolbar.dart';
import 'editor_ui_constants.dart';
import 'effect_filter.dart';
import 'export_card.dart';
import 'prompt_composer.dart';
import 'prompt_error_card.dart';
import 'prompt_errors.dart';
import 'prompt_progress.dart';
import 'shimmer.dart';
import 'thumbnail_maker.dart';
import 'time_text.dart';

class EditorScreen extends ConsumerWidget {
  const EditorScreen({super.key, required this.videoPath, this.prompt = ''});

  final String videoPath;

  final String prompt;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final editor = ref.watch(editorControllerProvider(videoPath));
    return Scaffold(
      backgroundColor: AppColors.editorBackground,
      appBar: AppBar(
        actions: [
          _ScreenAction(videoPath: videoPath),
          const SizedBox(width: AppSpacing.medium),
        ],
      ),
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

/// Export while editing, and back to editing after that.
class _ScreenAction extends ConsumerWidget {
  const _ScreenAction({required this.videoPath});

  final String videoPath;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(editorControllerProvider(videoPath)).value;
    final isWorking = ref.watch(
      trimSuggestionProvider(videoPath).select((status) => status.isWorking),
    );
    final isExporting = ref.watch(exportProvider(videoPath)) is ExportRunning;
    if (state == null || isExporting) return const SizedBox.shrink();

    final controller = ref.read(editorControllerProvider(videoPath).notifier);
    if (state.isFinished) {
      return AppButton(label: EditorUiConstants.edit, onTap: controller.reopen);
    }
    return AppButton(
      label: EditorUiConstants.export,
      isMain: true,
      onTap: isWorking
          ? null
          : () {
              HapticFeedback.heavyImpact();
              hideKeyboard();
              controller.finish();
              ref
                  .read(exportProvider(videoPath).notifier)
                  .start(state.timeline);
            },
    );
  }
}

enum _Tool { effect, transition }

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
  int? _selectedClip;
  bool _isAddingClip = false;

  /// The tool with an open panel, and the clip it works on.
  ({_Tool tool, int clip})? _panel;

  TrimSuggestionController get _suggestion =>
      ref.read(trimSuggestionProvider(widget.videoPath).notifier);

  bool get _isWorking =>
      ref.read(trimSuggestionProvider(widget.videoPath)).isWorking;

  @override
  void initState() {
    super.initState();
    // Not `watch`, which waits for a frame, and there are none in the background.
    ref.listenManual(workNotificationProvider(widget.videoPath), (_, _) {});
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
    hideKeyboard();
    HapticFeedback.selectionClick();
    _resultTimer?.cancel();
    _promptField.clear();
    setState(() {
      _promptError = null;
      _lastPrompt = text;
      _sentPrompt = (text: text, from: from);
    });
    unawaited(_suggestion.suggest(text, selectedPart: _selectedPart));
  }

  EditorController get _controller =>
      ref.read(editorControllerProvider(widget.videoPath).notifier);

  /// An edit can leave fewer clips than there were.
  int? _selectedIn(Timeline? timeline) {
    final index = _selectedClip;
    if (index == null || timeline == null) return null;
    return index < timeline.parts.length ? index : null;
  }

  TimeRange? get _selectedPart {
    final timeline = widget.state?.timeline;
    final index = _selectedIn(timeline);
    return index == null ? null : timeline?.parts[index];
  }

  String? _clipLabel(int? index) {
    final part = _selectedPart;
    if (index == null || part == null) return null;
    return 'Clip ${index + 1} · ${_seconds(part.length)}';
  }

  void _selectClip(int? index) => setState(() {
    _selectedClip = index;
    if (index != null && _panel?.tool == _Tool.effect) {
      _panel = (tool: _Tool.effect, clip: index);
    } else if (_panel?.tool == _Tool.transition) {
      _panel = null;
    }
  });

  /// What back does before it leaves the editor. Nothing means it can leave.
  VoidCallback? _backStep(EditorState? state) {
    if (widget.isKeyboardOpen) return hideKeyboard;
    if (_isWorking) return _stopPrompt;
    if (_panelIn(state) != null) return _closePanel;
    if (state == null || !state.isFinished) return null;
    final isExporting =
        ref.read(exportProvider(widget.videoPath)) is ExportRunning;
    return isExporting ? _stopExport : _controller.reopen;
  }

  void _closePanel() => setState(() => _panel = null);

  /// An undo can take away the clip that the panel was open for.
  ({_Tool tool, int clip})? _panelIn(EditorState? state) {
    final panel = _panel;
    if (panel == null || state == null || state.isFinished) return null;
    final isGone =
        panel.clip >= state.timeline.parts.length ||
        (panel.tool == _Tool.transition && panel.clip == 0);
    return isGone ? null : panel;
  }

  void _split() {
    if (!_controller.split()) {
      return showMessage(context, EditorUiConstants.splitTooClose);
    }
    HapticFeedback.mediumImpact();
    _selectClip(null);
  }

  void _deleteClip(Timeline timeline) {
    final index = _selectedIn(timeline);
    if (timeline.parts.length == 1) {
      return showMessage(context, EditorUiConstants.lastClip);
    }
    if (index == null) return showMessage(context, EditorUiConstants.pickClip);
    HapticFeedback.mediumImpact();
    _controller.removePart(index);
    _selectClip(null);
  }

  void _openEffects(EditorState state) {
    final shown = state.timeline.locate(state.playhead.value).index;
    final target = _selectedIn(state.timeline) ?? shown;
    _controller.pause();
    if (target != shown) _controller.scrubTo(state.timeline.startOf(target));
    HapticFeedback.selectionClick();
    setState(() {
      _selectedClip = target;
      _panel = (tool: _Tool.effect, clip: target);
    });
  }

  void _moveClip(int from, int to) {
    HapticFeedback.mediumImpact();
    _controller.movePart(from, to);
    _selectClip(null);
  }

  Future<void> _addClip(Timeline timeline) async {
    final timeLeft = AppConfig.instance.maxVideoLength - timeline.videoLength;
    if (timeline.videos.length >= EditorConstants.maxVideos) {
      return showMessage(context, EditorUiConstants.tooManyVideos);
    }
    HapticFeedback.selectionClick();
    _controller.pause();
    _selectClip(null);
    final isWanted = await showAppModal<bool>(
      context,
      builder: (_) => AddClipModal(timeLeft: timeLeft),
    );
    if (!mounted || isWanted != true) return;

    setState(() => _isAddingClip = true);
    try {
      final path = await ref.read(videoPickerProvider).pickFromGallery();
      if (!mounted || path == null) return;
      await _controller.addVideo(path);
      if (mounted) HapticFeedback.mediumImpact();
    } on VideoTooLongException {
      if (!mounted) return;
      showMessage(
        context,
        'That is too long. ${clockTime(timeLeft)} more fits here',
      );
    } on Object catch (error) {
      debugPrint('Could not add the video: $error');
      if (mounted) showMessage(context, EditorUiConstants.badVideo);
    } finally {
      if (mounted) setState(() => _isAddingClip = false);
    }
  }

  /// Without an [index] it is the cut before the selected clip, or before the
  /// clip on the screen.
  void _openTransitions(EditorState state, [int? index]) {
    final timeline = state.timeline;
    if (timeline.parts.length == 1) {
      return showMessage(context, EditorUiConstants.noCut);
    }
    final clip =
        index ??
        _selectedIn(timeline) ??
        timeline.locate(state.playhead.value).index;
    final target = clip == 0 ? 1 : clip;
    _controller.showCut(target);
    HapticFeedback.selectionClick();
    setState(() {
      _selectedClip = null;
      _panel = (tool: _Tool.transition, clip: target);
    });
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
    setState(() {
      _hasSuggestion = true;
      // The clips can be different ones now.
      _selectedClip = null;
    });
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
    final selectedClip = _selectedIn(state?.timeline);
    final isFinished = state != null && state.isFinished;
    final panel = _panelIn(state);
    // A change by hand or an undo makes the answer out of date.
    final isAnswerShown =
        answer != null && sentPrompt == null && answer.edit == state?.edit;

    final backStep = _backStep(state);

    return PopScope(
      canPop: backStep == null,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) backStep?.call();
      },
      child: Stack(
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
                                  state: state,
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
              if (!isFinished) ...[
                const SizedBox(height: AppSpacing.small),
                // A late answer must not replace an edit made by hand.
                IgnorePointer(
                  ignoring: isWorking || state == null,
                  child: state == null
                      ? const _TimelinePlaceholder()
                      : _tools(state, selectedClip),
                ),
              ],
              const SizedBox(height: AppSpacing.medium),
              SettleSize(
                duration: AppMotion.cut,
                child: isFinished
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
                    : state != null && panel != null
                    ? _toolPanel(state, panel)
                    : _CutAction(
                        composer: PromptComposer(
                          key: _composerKey,
                          field: _promptField,
                          hint: isWorking
                              ? 'Finding it...'
                              : selectedClip != null
                              ? 'What should change here?'
                              : _hasSuggestion
                              ? 'Ask for a change'
                              : 'Ask the AI to edit…',
                          isWorking: isWorking,
                          onSend: _sendPrompt,
                          onStop: _stopPrompt,
                          clipLabel: _clipLabel(selectedClip),
                          onRemoveClip: () => _selectClip(null),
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
      ),
    );
  }

  List<Uint8List?> _framesOf(SourceVideo video) =>
      ref
          .watch(
            timelineFramesProvider((
              videoPath: video.path,
              videoLength: video.length,
            )),
          )
          .value ??
      const [];

  Widget _toolPanel(EditorState state, ({_Tool tool, int clip}) panel) {
    final timeline = state.timeline;
    final clip = panel.clip;
    final part = timeline.parts[clip];

    Uint8List? frameOf(int index) {
      final part = timeline.parts[index];
      final video = timeline.videoOf(part);
      final frames = _framesOf(video);
      final middle = part.start + part.length ~/ 2 - video.start;
      final frame =
          frames.length * middle.inMicroseconds ~/ video.length.inMicroseconds;
      return frame < frames.length ? frames[frame] : null;
    }

    return switch (panel.tool) {
      _Tool.effect => EditPanel(
        key: const ValueKey(_Tool.effect),
        title: EditorUiConstants.effect,
        detail: 'Clip ${clip + 1} · ${_seconds(part.length)}',
        onClose: _closePanel,
        cards: [
          for (final effect in PartEffect.values)
            EffectCard(
              effect: effect,
              frame: frameOf(clip),
              isPicked: effect == part.effect,
              onTap: () {
                HapticFeedback.selectionClick();
                _controller.setEffect(clip, effect);
              },
            ),
        ],
      ),
      _Tool.transition => EditPanel(
        key: const ValueKey(_Tool.transition),
        title: EditorUiConstants.transition,
        detail: 'Clip $clip to clip ${clip + 1}',
        onClose: _closePanel,
        cards: [
          for (final transition in PartTransition.values)
            TransitionCard(
              transition: transition,
              before: frameOf(clip - 1),
              after: frameOf(clip),
              isPicked: transition == part.transition,
              onTap: () {
                HapticFeedback.selectionClick();
                _controller
                  ..setTransition(clip, transition)
                  ..playCut(clip);
              },
            ),
        ],
      ),
    };
  }

  Widget _tools(EditorState state, int? selectedClip) {
    final timeline = state.timeline;
    return Column(
      spacing: AppSpacing.small,
      children: [
        if (!widget.isKeyboardOpen)
          PlaybackBar(
            state: state,
            onPlay: _controller.togglePlayback,
            onUndo: _controller.undo,
            onRedo: _controller.redo,
          ),
        ClipTimeline(
          playhead: state.playhead,
          video: state.video,
          timeline: timeline,
          frames: [for (final video in timeline.videos) _framesOf(video)],
          isAdding: _isAddingClip,
          onAdd: () => _addClip(timeline),
          selectedIndex: selectedClip,
          onSelect: _selectClip,
          onTransition: (index) => _openTransitions(state, index),
          onMove: _moveClip,
          onScrubStart: _controller.startScrub,
          onScrub: _controller.scrubTo,
          onTrimStart: _controller.startDrag,
          onStartMoved: (index, position) =>
              _controller.moveStart(position, index: index),
          onEndMoved: (index, position) =>
              _controller.moveEnd(position, index: index),
          onTrimEnd: (index) => _controller.endDrag(index: index),
        ),
        if (!widget.isKeyboardOpen && _panelIn(state) == null)
          EditTools(
            onSplit: _split,
            onDelete: () => _deleteClip(timeline),
            onEffect: () => _openEffects(state),
            onTransition: () => _openTransitions(state),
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
  const _Preview({required this.state, required this.onTap});

  final EditorState state;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final video = state.video;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Center(
        child: AspectRatio(
          aspectRatio: state.frameRatio,
          child: ValueListenableBuilder(
            valueListenable: state.playhead,
            builder: (context, keptTime, player) => Stack(
              fit: StackFit.expand,
              children: [
                ColorFiltered(
                  colorFilter: effectFilter(state.shownPart.effect),
                  child: player,
                ),
                _TransitionCover(state.timeline.coverAt(keptTime)),
              ],
            ),
            child: ColoredBox(
              color: Colors.black,
              child: Center(
                child: AspectRatio(
                  aspectRatio: video.value.aspectRatio,
                  child: VideoPlayer(video),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TransitionCover extends StatelessWidget {
  const _TransitionCover(this.cover);

  final ({PartTransition transition, double amount}) cover;

  @override
  Widget build(BuildContext context) {
    final color = transitionColor(cover.transition);
    // The position comes in steps, so the cover glides from one to the next.
    return AnimatedContainer(
      duration: AppMotion.of(context, EditorUiConstants.positionStep),
      color: color.withValues(alpha: cover.amount),
    );
  }
}

class _TimelinePlaceholder extends StatelessWidget {
  const _TimelinePlaceholder();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: AppSizes.timelineHeight,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppSizes.radius),
      ),
      child: const Shimmer(),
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
  });

  final Widget composer;
  final Widget? answer;
  final PromptError? error;
  final VoidCallback onRetry;
  final VoidCallback onOpenSettings;

  final bool isCompact;

  @override
  Widget build(BuildContext context) {
    final error = this.error;
    final answer = isCompact || this.error != null ? null : this.answer;
    return Column(
      children: [
        if (answer != null) ...[
          answer,
          const SizedBox(height: AppSpacing.small),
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
  final kept = parts.length == 1 && timeline.videos.length == 1
      ? 'Kept ${clockTime(timeline.start)} to ${clockTime(timeline.end)}'
      : parts.length == 1
      ? 'Kept 1 part, ${clockTime(timeline.length)} in total'
      : 'Kept ${parts.length} parts, ${clockTime(timeline.length)} in total';
  return kept;
}
