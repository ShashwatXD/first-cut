import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:video_player/video_player.dart';

import '../../config/app_config.dart';
import '../../design/design.dart';
import '../../providers/providers.dart';
import 'shimmer.dart';

enum _Handle { start, end }

class TrimTimeline extends StatefulWidget {
  const TrimTimeline({
    super.key,
    required this.video,
    required this.trim,
    required this.frames,
    required this.isCut,
    required this.onDragStart,
    required this.onStartMoved,
    required this.onEndMoved,
    required this.onDragEnd,
  });

  final VideoPlayerController video;
  final TrimRange trim;
  final List<Uint8List?> frames;

  /// Turning this on plays the cut and stops further trimming.
  final bool isCut;
  final VoidCallback onDragStart;
  final ValueChanged<Duration> onStartMoved;
  final ValueChanged<Duration> onEndMoved;
  final VoidCallback onDragEnd;

  @override
  State<TrimTimeline> createState() => _TrimTimelineState();
}

class _TrimTimelineState extends State<TrimTimeline>
    with TickerProviderStateMixin {
  late final AnimationController _cut = AnimationController(
    vsync: this,
    duration: AppMotion.cut,
    value: widget.isCut ? 1 : 0,
  );

  /// Moves the handles when something other than a finger changes the trim.
  late final AnimationController _slide = AnimationController(
    vsync: this,
    duration: AppMotion.cut,
    value: 1,
  );
  late TrimRange _slideFrom = widget.trim;
  _Handle? _activeHandle;
  double _grabOffset = 0;
  bool _isAtLimit = false;

  @override
  void didUpdateWidget(TrimTimeline oldWidget) {
    super.didUpdateWidget(oldWidget);
    final isMoved =
        widget.trim.start != oldWidget.trim.start ||
        widget.trim.end != oldWidget.trim.end;
    if (isMoved &&
        _activeHandle == null &&
        !MediaQuery.disableAnimationsOf(context)) {
      _slideFrom = oldWidget.trim;
      _slide.forward(from: 0);
    }
    if (widget.isCut == oldWidget.isCut) return;
    if (!widget.isCut) {
      _cut.value = 0;
    } else if (MediaQuery.disableAnimationsOf(context)) {
      _cut.value = 1;
    } else {
      _cut.forward();
    }
  }

  @override
  void dispose() {
    _cut.dispose();
    _slide.dispose();
    super.dispose();
  }

  double _toX(Duration position, double width) =>
      width * position.inMicroseconds / widget.trim.videoLength.inMicroseconds;

  void _startDrag(double touchX, double width) {
    if (widget.isCut) return;
    final startX = _toX(widget.trim.start, width);
    final endX = _toX(widget.trim.end, width);
    final isStartCloser = (touchX - startX).abs() < (touchX - endX).abs();
    setState(() => _activeHandle = isStartCloser ? _Handle.start : _Handle.end);
    _grabOffset = touchX - (isStartCloser ? startX : endX);
    _slide.value = 1;
    HapticFeedback.selectionClick();
    widget.onDragStart();
  }

  void _moveDrag(double touchX, double width) {
    final trim = widget.trim;
    final position = trim.videoLength * ((touchX - _grabOffset) / width);
    switch (_activeHandle) {
      case _Handle.start:
        _setAtLimit(trim.withStart(position).start != position);
        widget.onStartMoved(position);
      case _Handle.end:
        _setAtLimit(trim.withEnd(position).end != position);
        widget.onEndMoved(position);
      case null:
        return;
    }
  }

  void _setAtLimit(bool isAtLimit) {
    if (isAtLimit == _isAtLimit) return;
    if (isAtLimit) HapticFeedback.mediumImpact();
    setState(() => _isAtLimit = isAtLimit);
  }

  void _endDrag() {
    if (_activeHandle == null) return;
    setState(() {
      _activeHandle = null;
      _isAtLimit = false;
    });
    HapticFeedback.selectionClick();
    widget.onDragEnd();
  }

  @override
  Widget build(BuildContext context) {
    // The handles sit outside the kept part, so they never cover its frames.
    const inset = AppSizes.trimHandleWidth;
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth - inset * 2;
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onHorizontalDragStart: (details) =>
              _startDrag(details.localPosition.dx - inset, width),
          onHorizontalDragUpdate: (details) =>
              _moveDrag(details.localPosition.dx - inset, width),
          onHorizontalDragEnd: (_) => _endDrag(),
          onHorizontalDragCancel: _endDrag,
          child: Container(
            height: AppSizes.timelineHeight,
            padding: const EdgeInsets.symmetric(horizontal: inset),
            child: AnimatedBuilder(
              animation: Listenable.merge([_cut, _slide]),
              builder: (context, _) => _buildLayers(width),
            ),
          ),
        );
      },
    );
  }

  Widget _buildLayers(double width) {
    final slid = AppMotion.settle.transform(_slide.value);
    double slideTo(Duration from, Duration to) =>
        lerpDouble(_toX(from, width), _toX(to, width), slid)!;
    final startX = slideTo(_slideFrom.start, widget.trim.start);
    final endX = slideTo(_slideFrom.end, widget.trim.end);
    final discarded = AppMotion.cutDiscard.transform(_cut.value);
    final expanded = AppMotion.cutExpand.transform(_cut.value);
    final keptLeft = startX * (1 - expanded);
    final keptRight = lerpDouble(endX, width, expanded)!;
    final scale = (keptRight - keptLeft) / (endX - startX);
    final slide = AppMotion.discardOffset * discarded;

    return Stack(
      clipBehavior: Clip.none,
      children: [
        if (_cut.isDismissed) ...[
          Positioned.fill(
            child: _FrameStrip(
              frames: widget.frames,
              left: 0,
              stripWidth: width,
              width: width,
            ),
          ),
          _Shade(left: 0, width: startX),
          _Shade(left: endX, width: width - endX),
        ] else ...[
          for (final (left, right, offset) in [
            (0.0, startX, -slide),
            (endX, width, slide),
          ])
            Positioned(
              left: left + offset,
              width: right - left,
              top: 0,
              bottom: 0,
              child: Opacity(
                opacity: 1 - discarded,
                child: _FrameStrip(
                  frames: widget.frames,
                  left: -left,
                  stripWidth: width,
                  width: right - left,
                ),
              ),
            ),
          Positioned(
            left: keptLeft,
            width: keptRight - keptLeft,
            top: 0,
            bottom: 0,
            child: _FrameStrip(
              frames: widget.frames,
              left: -startX * scale,
              stripWidth: width * scale,
              width: keptRight - keptLeft,
            ),
          ),
        ],
        ValueListenableBuilder(
          valueListenable: widget.video,
          builder: (context, value, child) => Positioned(
            left: (keptLeft + (_toX(value.position, width) - startX) * scale)
                .clamp(
                  keptLeft,
                  math.max(keptLeft, keptRight - AppSizes.playheadWidth),
                ),
            top: 0,
            bottom: 0,
            width: AppSizes.playheadWidth,
            child: child!,
          ),
          child: const ColoredBox(color: AppColors.textPrimary),
        ),
        if (discarded < 1)
          Positioned(
            left: keptLeft - AppSizes.trimHandleWidth,
            width: keptRight - keptLeft + AppSizes.trimHandleWidth * 2,
            top: 0,
            bottom: 0,
            child: Opacity(
              opacity: 1 - discarded,
              child: _TrimFrame(activeHandle: _activeHandle),
            ),
          ),
        if (_isAtLimit)
          Positioned(
            left:
                (_activeHandle == _Handle.start ? startX : endX) -
                AppSizes.limitLineWidth / 2,
            width: AppSizes.limitLineWidth,
            top: -AppSizes.limitLineOverhang,
            bottom: -AppSizes.limitLineOverhang,
            child: const ColoredBox(color: AppColors.limit),
          ),
      ],
    );
  }
}

/// Shows the part of the strip that falls inside [width].
class _FrameStrip extends StatelessWidget {
  const _FrameStrip({
    required this.frames,
    required this.left,
    required this.stripWidth,
    required this.width,
  });

  final List<Uint8List?> frames;

  /// Where the full strip starts. Negative when its start is out of view.
  final double left;
  final double stripWidth;
  final double width;

  @override
  Widget build(BuildContext context) {
    final frameCount = AppConfig.instance.timelineFrameCount;
    final frameWidth = stripWidth / frameCount;
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppSizes.radius),
      child: Stack(
        children: [
          Positioned.fill(
            child: frames.length < frameCount
                ? const Shimmer()
                : const ColoredBox(color: AppColors.surface),
          ),
          for (var index = 0; index < frameCount; index++)
            if (left + frameWidth * index < width &&
                left + frameWidth * (index + 1) > 0)
              Positioned(
                key: ValueKey(index),
                left: left + frameWidth * index,
                width: frameWidth,
                top: 0,
                bottom: 0,
                child: AnimatedSwitcher(
                  duration: AppMotion.of(context, AppMotion.standard),
                  layoutBuilder: (current, previous) => Stack(
                    fit: StackFit.expand,
                    children: [...previous, ?current],
                  ),
                  child: _frameAt(index),
                ),
              ),
        ],
      ),
    );
  }

  Widget? _frameAt(int index) {
    final bytes = index < frames.length ? frames[index] : null;
    if (bytes == null) return null;
    // A frame wider than its picture repeats it instead of zooming in.
    return Image.memory(
      bytes,
      fit: BoxFit.fitHeight,
      repeat: ImageRepeat.repeatX,
      gaplessPlayback: true,
    );
  }
}

class _Shade extends StatelessWidget {
  const _Shade({required this.left, required this.width});

  final double left;
  final double width;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      left: left,
      width: width,
      top: 0,
      bottom: 0,
      child: const ColoredBox(color: AppColors.timelineShade),
    );
  }
}

class _TrimFrame extends StatelessWidget {
  const _TrimFrame({required this.activeHandle});

  final _Handle? activeHandle;

  double _widthOf(_Handle handle) => handle == activeHandle
      ? AppSizes.trimHandleActiveWidth
      : AppSizes.trimHandleWidth;

  BorderSide _side(double width) =>
      BorderSide(color: AppColors.selection, width: width);

  @override
  Widget build(BuildContext context) {
    final duration = AppMotion.of(context, AppMotion.quick);
    return Stack(
      fit: StackFit.expand,
      children: [
        // Animates only the widths. An animated border can round its colours
        // differently, and then it cannot be painted with a radius.
        TweenAnimationBuilder(
          tween: EdgeInsetsTween(
            end: EdgeInsets.fromLTRB(
              _widthOf(_Handle.start),
              AppSizes.trimBorder,
              _widthOf(_Handle.end),
              AppSizes.trimBorder,
            ),
          ),
          duration: duration,
          curve: Curves.easeOut,
          builder: (context, widths, _) => DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppSizes.radius),
              border: Border(
                top: _side(widths.top),
                bottom: _side(widths.bottom),
                left: _side(widths.left),
                right: _side(widths.right),
              ),
            ),
          ),
        ),
        for (final handle in _Handle.values)
          Align(
            alignment: handle == _Handle.start
                ? Alignment.centerLeft
                : Alignment.centerRight,
            child: AnimatedContainer(
              duration: duration,
              curve: Curves.easeOut,
              width: AppSizes.trimGripWidth,
              height: handle == activeHandle
                  ? AppSizes.trimGripActiveHeight
                  : AppSizes.trimGripHeight,
              margin: const EdgeInsets.symmetric(
                horizontal:
                    (AppSizes.trimHandleWidth - AppSizes.trimGripWidth) / 2,
              ),
              color: AppColors.onSelection,
            ),
          ),
      ],
    );
  }
}
