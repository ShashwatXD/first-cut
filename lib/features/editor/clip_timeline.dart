import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:video_player/video_player.dart';

import '../../design/design.dart';
import '../../providers/providers.dart';
import '../../widgets/widgets.dart';
import 'editor_ui_constants.dart';
import 'effect_filter.dart';
import 'frame_strip.dart';

enum _Edge { start, end }

typedef _Lift = ({int index, int target, double fingerX});

typedef _Trim = ({_Edge edge, int index, Duration from, double fromX});

/// The clips of the finished cut, side by side. The line in the middle stays
/// still and the clips move under it. Holding a clip shows the whole cut at
/// once, so the clip can go anywhere.
class ClipTimeline extends StatefulWidget {
  const ClipTimeline({
    super.key,
    required this.playhead,
    required this.video,
    required this.timeline,
    required this.frames,
    required this.selectedIndex,
    required this.onSelect,
    required this.onTransition,
    required this.onMove,
    required this.onScrubStart,
    required this.onScrub,
    required this.onTrimStart,
    required this.onStartMoved,
    required this.onEndMoved,
    required this.onTrimEnd,
    required this.isAdding,
    required this.onAdd,
  });

  final ValueListenable<Duration> playhead;
  final VideoPlayerController video;
  final Timeline timeline;

  /// The frames of each video of the timeline, in the same order.
  final List<List<Uint8List?>> frames;
  final int? selectedIndex;
  final ValueChanged<int?> onSelect;

  /// Gets the clip that the transition leads to.
  final ValueChanged<int> onTransition;
  final void Function(int from, int to) onMove;
  final VoidCallback onScrubStart;
  final ValueChanged<Duration> onScrub;
  final VoidCallback onTrimStart;
  final void Function(int index, Duration position) onStartMoved;
  final void Function(int index, Duration position) onEndMoved;
  final ValueChanged<int> onTrimEnd;
  final bool isAdding;
  final VoidCallback onAdd;

  @override
  State<ClipTimeline> createState() => _ClipTimelineState();
}

class _ClipTimelineState extends State<ClipTimeline> {
  final _scroll = ScrollController();
  final Map<int, Offset> _fingers = {};
  double _secondWidth = AppSizes.secondWidth;
  ({double distance, double secondWidth, Duration keptTime})? _pinch;
  _Trim? _trim;
  _Lift? _lift;
  double _trimmedWidth = 0;
  bool _isScrubbing = false;
  bool _isAtLimit = false;

  @override
  void initState() {
    super.initState();
    widget.playhead.addListener(_followPlayhead);
    _followAfterLayout();
  }

  @override
  void didUpdateWidget(ClipTimeline oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.playhead != oldWidget.playhead) {
      oldWidget.playhead.removeListener(_followPlayhead);
      widget.playhead.addListener(_followPlayhead);
    }
    if (widget.timeline != oldWidget.timeline) _followAfterLayout();
  }

  @override
  void dispose() {
    widget.playhead.removeListener(_followPlayhead);
    _scroll.dispose();
    super.dispose();
  }

  double _toWidth(Duration length) =>
      _secondWidth * length.inMicroseconds / Duration.microsecondsPerSecond;

  Duration _toDuration(double width) =>
      const Duration(seconds: 1) * (width / _secondWidth);

  void _followAfterLayout() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _followPlayhead();
    });
  }

  void _followPlayhead() {
    if (!_scroll.hasClients || _isScrubbing || _trim != null) return;
    if (_pinch != null || _lift != null) return;
    final target = _toWidth(widget.playhead.value);
    final step = target - _scroll.offset;
    final isNextStep = step > 0 && step < _secondWidth;
    if (widget.video.value.isPlaying &&
        isNextStep &&
        !MediaQuery.disableAnimationsOf(context)) {
      _scroll.animateTo(
        target,
        duration: EditorUiConstants.positionStep,
        curve: Curves.linear,
      );
    } else if (step != 0) {
      _scroll.jumpTo(target);
    }
  }

  /// Moving with the video also scrolls, but only a finger has drag details.
  bool _onScroll(ScrollNotification notification) {
    switch (notification) {
      case ScrollStartNotification(dragDetails: _?) when !_isScrubbing:
        _isScrubbing = true;
        widget.onScrubStart();
      case ScrollUpdateNotification() when _isScrubbing && _pinch == null:
        widget.onScrub(_toDuration(math.max(0, notification.metrics.pixels)));
      case ScrollEndNotification():
        _isScrubbing = false;
      case _:
    }
    return true;
  }

  void _onFingerDown(PointerDownEvent event) {
    _fingers[event.pointer] = event.position;
    if (_fingers.length != 2 || _trim != null) return;
    setState(
      () => _pinch = (
        distance: _fingerDistance(),
        secondWidth: _secondWidth,
        keptTime: _toDuration(_scroll.offset),
      ),
    );
  }

  void _onFingerMove(PointerMoveEvent event) {
    if (!_fingers.containsKey(event.pointer)) return;
    _fingers[event.pointer] = event.position;
    final pinch = _pinch;
    if (pinch == null || pinch.distance == 0) return;
    setState(
      () => _secondWidth =
          (pinch.secondWidth * _fingerDistance() / pinch.distance).clamp(
            AppSizes.minSecondWidth,
            AppSizes.maxSecondWidth,
          ),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _scroll.jumpTo(_toWidth(pinch.keptTime));
    });
  }

  void _onFingerUp(PointerEvent event) {
    _fingers.remove(event.pointer);
    if (_pinch != null) setState(() => _pinch = null);
  }

  double _fingerDistance() =>
      (_fingers.values.first - _fingers.values.last).distance;

  void _startLift(int index, double fingerX) {
    if (widget.timeline.parts.length == 1) return;
    HapticFeedback.mediumImpact();
    widget.onScrubStart();
    widget.onSelect(null);
    setState(() => _lift = (index: index, target: index, fingerX: fingerX));
  }

  void _moveLift(double fingerX, double viewWidth) {
    final lift = _lift;
    if (lift == null) return;
    var left = 0.0;
    var target = 0;
    for (final (index, part) in widget.timeline.parts.indexed) {
      if (index == lift.index) continue;
      final width = _toTrayWidth(part.length, viewWidth);
      if (fingerX > left + width / 2) target++;
      left += width;
    }
    if (target != lift.target) HapticFeedback.selectionClick();
    setState(
      () => _lift = (index: lift.index, target: target, fingerX: fingerX),
    );
  }

  void _endLift({bool isDropped = true}) {
    final lift = _lift;
    if (lift == null) return;
    setState(() => _lift = null);
    if (isDropped && lift.target != lift.index) {
      widget.onMove(lift.index, lift.target);
    }
    _followAfterLayout();
  }

  /// While a clip is lifted, the whole cut fits the screen.
  double _toTrayWidth(Duration length, double viewWidth) =>
      viewWidth * length.inMicroseconds / widget.timeline.length.inMicroseconds;

  /// Where every clip starts on the tray, with a gap for the lifted one.
  List<double> _trayLefts(_Lift lift, double viewWidth) {
    final parts = widget.timeline.parts;
    final order = [
      for (var index = 0; index < parts.length; index++)
        if (index != lift.index) index,
    ]..insert(lift.target, lift.index);
    final lefts = List.filled(parts.length, 0.0);
    var left = _scroll.offset;
    for (final index in order) {
      lefts[index] = left;
      left += _toTrayWidth(parts[index].length, viewWidth);
    }
    lefts[lift.index] =
        _scroll.offset +
        lift.fingerX -
        _toTrayWidth(parts[lift.index].length, viewWidth) / 2;
    return lefts;
  }

  void _startTrim(_Edge edge, int index, double fingerX) {
    final part = widget.timeline.parts[index];
    HapticFeedback.selectionClick();
    setState(() {
      _trimmedWidth = _toWidth(widget.timeline.length);
      _trim = (
        edge: edge,
        index: index,
        from: edge == _Edge.start ? part.start : part.end,
        fromX: fingerX,
      );
    });
    widget.onTrimStart();
  }

  void _moveTrim(double fingerX) {
    final trim = _trim;
    if (trim == null) return;
    final position = trim.from + _toDuration(fingerX - trim.fromX);
    final timeline = widget.timeline;
    final index = trim.index;
    switch (trim.edge) {
      case _Edge.start:
        final moved = timeline.withStart(position, index: index);
        _setAtLimit(moved.parts[index].start != position);
        widget.onStartMoved(index, position);
      case _Edge.end:
        final moved = timeline.withEnd(position, index: index);
        _setAtLimit(moved.parts[index].end != position);
        widget.onEndMoved(index, position);
    }
  }

  void _setAtLimit(bool isAtLimit) {
    if (isAtLimit == _isAtLimit) return;
    if (isAtLimit) HapticFeedback.mediumImpact();
    setState(() => _isAtLimit = isAtLimit);
  }

  void _endTrim() {
    final trim = _trim;
    if (trim == null) return;
    setState(() {
      _trim = null;
      _isAtLimit = false;
    });
    HapticFeedback.selectionClick();
    widget.onTrimEnd(trim.index);
    _followAfterLayout();
  }

  /// Keeps the other edge still while the start edge follows the finger.
  double _trimShift() {
    final trim = _trim;
    if (trim == null || trim.edge == _Edge.end) return 0;
    return _toWidth(widget.timeline.parts[trim.index].start - trim.from);
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: AppSizes.timelineHeight,
      child: LayoutBuilder(
        builder: (context, constraints) => Listener(
          onPointerDown: _onFingerDown,
          onPointerMove: _onFingerMove,
          onPointerUp: _onFingerUp,
          onPointerCancel: _onFingerUp,
          child: Stack(
            alignment: Alignment.center,
            children: [
              NotificationListener(
                onNotification: _onScroll,
                child: SingleChildScrollView(
                  controller: _scroll,
                  scrollDirection: Axis.horizontal,
                  physics: _pinch == null
                      ? const ClampingScrollPhysics()
                      : const NeverScrollableScrollPhysics(),
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => widget.onSelect(null),
                    child: _clips(constraints.maxWidth),
                  ),
                ),
              ),
              if (_lift == null)
                const IgnorePointer(
                  child: SizedBox(
                    width: AppSizes.playheadWidth,
                    height: double.infinity,
                    child: ColoredBox(color: AppColors.textPrimary),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _clips(double viewWidth) {
    final parts = widget.timeline.parts;
    final selected = widget.selectedIndex;
    final lift = _lift;
    var left = viewWidth / 2 + _trimShift();
    var lefts = <double>[];
    for (final part in parts) {
      lefts.add(left);
      left += _toWidth(part.length);
    }
    if (lift != null) lefts = _trayLefts(lift, viewWidth);
    final contentWidth = math.max(
      _toWidth(widget.timeline.length),
      _trim == null ? 0.0 : _trimmedWidth,
    );
    // The lifted clip comes last, so it is drawn over the others.
    final drawOrder = [
      for (var index = 0; index < parts.length; index++)
        if (index != lift?.index) index,
      ?lift?.index,
    ];
    return SizedBox(
      width: viewWidth + contentWidth,
      height: AppSizes.timelineHeight,
      child: Stack(
        children: [
          for (final index in drawOrder) _clip(index, lefts[index], viewWidth),
          if (lift != null)
            const SizedBox.shrink()
          else if (selected == null)
            for (var index = 1; index < parts.length; index++)
              Positioned(
                left: lefts[index] - AppSizes.transitionMark / 2,
                width: AppSizes.transitionMark,
                top: 0,
                bottom: 0,
                child: Center(
                  child: _TransitionMark(
                    isSet: parts[index].transition != PartTransition.none,
                    onTap: () => widget.onTransition(index),
                  ),
                ),
              )
          else ...[
            Positioned(
              left: lefts[selected],
              width: _toWidth(parts[selected].length),
              top: 0,
              bottom: 0,
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    border: Border.all(
                      color: AppColors.selection,
                      width: AppSizes.trimBorder,
                    ),
                  ),
                ),
              ),
            ),
            for (final edge in _Edge.values)
              Positioned(
                left: edge == _Edge.start
                    ? lefts[selected] - AppSizes.trimTouchWidth
                    : lefts[selected] + _toWidth(parts[selected].length),
                width: AppSizes.trimTouchWidth,
                top: 0,
                bottom: 0,
                child: GestureDetector(
                  key: ValueKey(edge),
                  behavior: HitTestBehavior.opaque,
                  onHorizontalDragStart: (details) =>
                      _startTrim(edge, selected, details.globalPosition.dx),
                  onHorizontalDragUpdate: (details) =>
                      _moveTrim(details.globalPosition.dx),
                  onHorizontalDragEnd: (_) => _endTrim(),
                  onHorizontalDragCancel: _endTrim,
                  child: _TrimHandle(
                    edge: edge,
                    isAtLimit: _isAtLimit && _trim?.edge == edge,
                  ),
                ),
              ),
          ],
          // Last, so the trim handles keep their finger when this goes away.
          if (lift == null && _trim == null)
            Positioned(
              // Leaves room for the trim handle of the last clip.
              left: left + AppSizes.trimTouchWidth,
              width: AppSizes.addClipWidth,
              top: 0,
              bottom: 0,
              child: _AddClip(isAdding: widget.isAdding, onTap: widget.onAdd),
            ),
        ],
      ),
    );
  }

  Widget _clip(int index, double left, double viewWidth) {
    final timeline = widget.timeline;
    final part = timeline.parts[index];
    final video = timeline.videoOf(part);
    final lift = _lift;
    double toWidth(Duration length) =>
        lift == null ? _toWidth(length) : _toTrayWidth(length, viewWidth);
    final width = toWidth(part.length);
    final isLifted = index == lift?.index;
    return AnimatedPositioned(
      key: ValueKey(index),
      duration: lift == null || isLifted
          ? Duration.zero
          : AppMotion.of(context, AppMotion.quick),
      curve: Curves.easeOut,
      left: left + AppSizes.clipGap,
      width: math.max(0, width - AppSizes.clipGap * 2),
      top: 0,
      bottom: 0,
      child: Semantics(
        label: 'Clip ${index + 1}',
        button: true,
        selected: index == widget.selectedIndex,
        child: GestureDetector(
          onTap: () {
            HapticFeedback.selectionClick();
            widget.onSelect(index == widget.selectedIndex ? null : index);
          },
          onLongPressStart: (details) =>
              _startLift(index, _toLocalX(details.globalPosition)),
          onLongPressMoveUpdate: (details) =>
              _moveLift(_toLocalX(details.globalPosition), viewWidth),
          onLongPressEnd: (_) => _endLift(),
          onLongPressCancel: () => _endLift(isDropped: false),
          child: Opacity(
            opacity: isLifted ? AppMotion.liftedOpacity : 1,
            child: Stack(
              fit: StackFit.expand,
              children: [
                ColorFiltered(
                  colorFilter: effectFilter(part.effect),
                  child: FrameStrip(
                    frames: widget.frames[timeline.videos.indexOf(video)],
                    left: -toWidth(part.start - video.start),
                    stripWidth: toWidth(video.length),
                    width: width,
                  ),
                ),
                if (part.effect != PartEffect.none) _EffectName(part.effect),
              ],
            ),
          ),
        ),
      ),
    );
  }

  double _toLocalX(Offset globalPosition) =>
      (context.findRenderObject()! as RenderBox)
          .globalToLocal(globalPosition)
          .dx;
}

class _AddClip extends StatelessWidget {
  const _AddClip({required this.isAdding, required this.onTap});

  final bool isAdding;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      label: EditorUiConstants.addClip,
      onTap: isAdding ? null : onTap,
      child: Container(
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: AppColors.surfaceRaised,
          border: Border.all(color: AppColors.outline),
          borderRadius: BorderRadius.circular(AppSizes.radius),
        ),
        child: isAdding
            ? const AppLoader()
            : const Icon(
                AppIcons.add,
                size: AppSizes.smallIcon,
                color: AppColors.textPrimary,
              ),
      ),
    );
  }
}

/// Some effects change the colours so little that the frames alone do not
/// show it.
class _EffectName extends StatelessWidget {
  const _EffectName(this.effect);

  final PartEffect effect;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.bottomLeft,
      child: Container(
        margin: const EdgeInsets.all(AppSpacing.tiny),
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.tiny),
        decoration: BoxDecoration(
          color: AppColors.modalBarrier,
          borderRadius: BorderRadius.circular(AppSpacing.tiny),
        ),
        child: Text(
          EditorUiConstants.effectLabels[effect]!,
          maxLines: 1,
          overflow: TextOverflow.clip,
          softWrap: false,
          style: AppTypography.time.copyWith(color: AppColors.textPrimary),
        ),
      ),
    );
  }
}

class _TransitionMark extends StatelessWidget {
  const _TransitionMark({required this.isSet, required this.onTap});

  final bool isSet;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      label: EditorUiConstants.transition,
      onTap: onTap,
      child: Container(
        width: AppSizes.transitionMark,
        height: AppSizes.transitionMark,
        decoration: BoxDecoration(
          color: isSet ? AppColors.action : AppColors.surfaceRaised,
          border: Border.all(color: AppColors.editorBackground),
          borderRadius: BorderRadius.circular(AppSpacing.small),
        ),
        child: Icon(
          AppIcons.transition,
          size: AppSizes.stepIcon,
          color: isSet ? AppColors.onAction : AppColors.textPrimary,
        ),
      ),
    );
  }
}

class _TrimHandle extends StatelessWidget {
  const _TrimHandle({required this.edge, required this.isAtLimit});

  final _Edge edge;
  final bool isAtLimit;

  @override
  Widget build(BuildContext context) {
    const radius = Radius.circular(AppSizes.sendRadius);
    final isStart = edge == _Edge.start;
    return Align(
      alignment: isStart ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        width: AppSizes.trimHandleWidth,
        height: double.infinity,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: isAtLimit ? AppColors.limit : AppColors.selection,
          borderRadius: BorderRadius.horizontal(
            left: isStart ? radius : Radius.zero,
            right: isStart ? Radius.zero : radius,
          ),
        ),
        child: const SizedBox(
          width: AppSizes.trimGripWidth,
          height: AppSizes.trimGripHeight,
          child: ColoredBox(color: AppColors.onSelection),
        ),
      ),
    );
  }
}
