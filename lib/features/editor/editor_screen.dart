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
import 'chat_panel.dart';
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
        // The chat scrolls far below the bar, so the bar must not light up.
        notificationPredicate: (_) => false,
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
  final _toolsKey = GlobalKey();
  final _messageKey = GlobalKey();
  Animation<double>? _pageEntrance;
  String? _sentPrompt;
  String? _lastPrompt;
  PromptError? _promptError;
  bool _hasSuggestion = false;
  int? _selectedClip;
  bool _isAddingClip = false;
  bool _isChatOpen = false;

  /// The chat takes the place of the timeline.
  bool _isChatTall = false;
  bool _isAnswerNew = false;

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

    hideKeyboard();
    HapticFeedback.selectionClick();
    _promptField.clear();
    setState(() {
      _promptError = null;
      _lastPrompt = text;
      _sentPrompt = text;
      _isChatOpen = true;
      _isChatTall = true;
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
    return 'Clip ${index + 1} · ${secondsText(part.length)}';
  }

  void _selectClip(int? index) => setState(() {
    _selectedClip = index;
    // The tools for the clip come back.
    if (index != null && !_isChatTall) _isChatOpen = false;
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
    if (state == null || !state.isFinished) {
      return _isChatShown ? _closeChat : null;
    }
    final isExporting =
        ref.read(exportProvider(widget.videoPath)) is ExportRunning;
    return isExporting ? _stopExport : _controller.reopen;
  }

  void _closePanel() => setState(() => _panel = null);

  void _openChat() {
    HapticFeedback.selectionClick();
    setState(() {
      _isChatOpen = true;
      _isChatTall = true;
    });
  }

  void _closeChat() => setState(() {
    _isChatOpen = false;
    _isAnswerNew = false;
  });

  /// A change by hand or an undo makes the answer out of date.
  bool get _isAnswerShown {
    final answer = ref.read(trimSuggestionProvider(widget.videoPath)).answer;
    return answer != null &&
        _sentPrompt == null &&
        answer.edit == widget.state?.edit;
  }

  bool get _isChatShown => _isChatOpen && (_isChatTall || _isAnswerShown);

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
    _promptField.text = _sentPrompt ?? '';
    setState(() {
      _sentPrompt = null;
      _isChatOpen = false;
    });
  }

  void _openSettings() {
    if (widget.state != null) {
      ref.read(editorControllerProvider(widget.videoPath).notifier).pause();
    }
    context.push(AppRoutes.settings);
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
      _sentPrompt = null;
      _isAnswerNew = true;
      // An answer needs room to read, and a new cut needs the timeline.
      _isChatTall = next.answer?.isReply ?? false;
      // The clips can be different ones now.
      if (!_isChatTall) _selectedClip = null;
    });
  }

  void _failPrompt(Object error) {
    _promptField.text = _sentPrompt ?? '';
    setState(() {
      _promptError = promptErrorOf(error);
      _sentPrompt = null;
      _isChatOpen = false;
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

    final backStep = _backStep(state);
    final turns = ref.watch(chatProvider(videoPath))?.turns ?? const [];

    final screenHeight = MediaQuery.sizeOf(context).height;
    final isKeyboardOpen = widget.isKeyboardOpen;
    // Next to the keyboard, only a big phone has room for the chat.
    final hasChatRoom =
        !isKeyboardOpen || (_isChatTall && screenHeight >= AppSizes.tallScreen);
    final isChatShown = _isChatShown && hasChatRoom && !isFinished;
    final isChatTall = isChatShown && _isChatTall;
    final error = isWorking ? null : _promptError;
    final Widget? message;
    if (isFinished || panel != null) {
      message = null;
    } else if (error != null) {
      message = PromptErrorCard(
        error: error,
        onRetry: _retryPrompt,
        onOpenSettings: _openSettings,
      );
    } else if (isChatShown) {
      message = ChatPanel(
        turns: turns,
        sentPrompt: sentPrompt,
        status: status,
        answer: _isAnswerShown ? answer : null,
        result: answer == null || answer.isReply
            ? EditorUiConstants.watched
            : _describeCut(answer.edit),
        isTall: isChatTall,
        isAnswerNew: _isAnswerNew,
        height: isKeyboardOpen
            ? AppSizes.chatWithKeyboard
            : screenHeight *
                  (isChatTall ? AppSizes.chatTallShare : AppSizes.chatShare),
        onRevealed: () => _isAnswerNew = false,
        onSuggestion: _sendSuggestion,
        onClose: isWorking ? null : _closeChat,
      );
    } else if (turns.isNotEmpty && !isWorking && !isKeyboardOpen) {
      message = ChatLine(turn: turns.last, onOpen: _openChat);
    } else {
      message = null;
    }
    final messageBox = Padding(
      key: _messageKey,
      padding: EdgeInsets.only(bottom: message == null ? 0 : AppSpacing.small),
      child: message,
    );

    // Hidden and not removed, so the zoom is still there later.
    final tools = Visibility(
      key: _toolsKey,
      visible: !isChatTall,
      maintainState: true,
      child: Padding(
        padding: const EdgeInsets.only(top: AppSpacing.small),
        // A late answer must not replace an edit made by hand.
        child: IgnorePointer(
          ignoring: isWorking || state == null,
          child: state == null
              ? const _TimelinePlaceholder()
              : _tools(state, selectedClip),
        ),
      ),
    );

    return PopScope(
      canPop: backStep == null,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) backStep?.call();
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: FootageFrame(
              child: _MakingVideo(
                isMaking: isWorking,
                child: _Fade(
                  child: state == null
                      ? null
                      : _Preview(
                          state: state,
                          onTap: controller.togglePlayback,
                        ),
                ),
              ),
            ),
          ),
          if (!isFinished)
            // The keyboard takes its space at once, so nothing can move slowly.
            widget.isKeyboardOpen
                ? tools
                : SettleSize(duration: AppMotion.cut, child: tools),
          const SizedBox(height: AppSpacing.medium),
          if (isKeyboardOpen)
            messageBox
          else
            SettleSize(
              duration: AppMotion.cut,
              // The composer stays in place while the space above it opens.
              alignment: Alignment.bottomCenter,
              child: messageBox,
            ),
          SettleSize(
            duration: AppMotion.cut,
            child: isFinished
                ? _CutResult(
                    videoPath: videoPath,
                    trim: state.timeline,
                    export: ExportCard(
                      status: exportStatus,
                      length: secondsText(state.timeline.length),
                      onRetry: () => _export(state.timeline),
                      onStop: _stopExport,
                      onOpenSettings: _openSettings,
                    ),
                    isExporting: exportStatus is ExportRunning,
                    onOpenSettings: _openSettings,
                  )
                : state != null && panel != null
                ? _toolPanel(state, panel)
                : PromptComposer(
                    field: _promptField,
                    hint: isWorking
                        ? EditorUiConstants.working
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
        detail: 'Clip ${clip + 1} · ${secondsText(part.length)}',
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
    final hasToolRoom =
        !_isChatShown ||
        MediaQuery.sizeOf(context).height >= AppSizes.tallScreen;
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
        if (!widget.isKeyboardOpen && _panelIn(state) == null && hasToolRoom)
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

/// The picture is out of focus until the AI has the cut.
class _MakingVideo extends StatelessWidget {
  const _MakingVideo({required this.isMaking, required this.child});

  final bool isMaking;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        TweenAnimationBuilder(
          tween: Tween<double>(end: isMaking ? AppMotion.previewBlur : 0),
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
        ),
        IgnorePointer(
          child: _Fade(child: isMaking ? const _MakingCover() : null),
        ),
      ],
    );
  }
}

class _MakingCover extends StatelessWidget {
  const _MakingCover();

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        const ColoredBox(color: AppColors.makingShade),
        if (!MediaQuery.disableAnimationsOf(context)) const _MovingLight(),
        Center(
          child: Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.medium,
              vertical: AppSpacing.small,
            ),
            decoration: const ShapeDecoration(
              color: AppColors.previewShade,
              shape: StadiumBorder(),
            ),
            child: const TextShimmer(
              child: Text(
                EditorUiConstants.watching,
                style: AppTypography.chip,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _MovingLight extends StatelessWidget {
  const _MovingLight();

  @override
  Widget build(BuildContext context) {
    return LoopBuilder(
      duration: AppMotion.movingLight,
      builder: (_, run, light) => FractionalTranslation(
        translation: Offset(Curves.easeInOut.transform(run) * 2 - 1, 0),
        child: light,
      ),
      child: const DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              Colors.transparent,
              AppColors.movingLight,
              Colors.transparent,
            ],
          ),
        ),
      ),
    );
  }
}

class _Fade extends StatelessWidget {
  const _Fade({required this.child});

  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final duration = AppMotion.of(context, AppMotion.standard);
    return AnimatedSwitcher(
      duration: duration,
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
