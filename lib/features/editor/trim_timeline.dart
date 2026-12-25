import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:video_player/video_player.dart';

import '../../config/app_config.dart';
import '../../design/design.dart';
import '../../providers/providers.dart';

enum _Handle { start, end }

class TrimTimeline extends StatefulWidget {
  const TrimTimeline({
    super.key,
    required this.video,
    required this.trim,
    required this.frames,
    required this.onDragStart,
    required this.onStartMoved,
    required this.onEndMoved,
    required this.onDragEnd,
  });

  final VideoPlayerController video;
  final TrimRange trim;
  final List<Uint8List?> frames;
  final VoidCallback onDragStart;
  final ValueChanged<Duration> onStartMoved;
  final ValueChanged<Duration> onEndMoved;
  final VoidCallback onDragEnd;

  @override
  State<TrimTimeline> createState() => _TrimTimelineState();
}

class _TrimTimelineState extends State<TrimTimeline> {
  _Handle _activeHandle = _Handle.start;
  double _grabOffset = 0;

  double _toX(Duration position, double width) =>
      width * position.inMicroseconds / widget.trim.videoLength.inMicroseconds;

  void _startDrag(double touchX, double width) {
    final startX = _toX(widget.trim.start, width);
    final endX = _toX(widget.trim.end, width);
    final isStartCloser = (touchX - startX).abs() < (touchX - endX).abs();
    _activeHandle = isStartCloser ? _Handle.start : _Handle.end;
    _grabOffset = touchX - (isStartCloser ? startX : endX);
    HapticFeedback.selectionClick();
    widget.onDragStart();
  }

  void _moveDrag(double touchX, double width) {
    final position = widget.trim.videoLength * ((touchX - _grabOffset) / width);
    switch (_activeHandle) {
      case _Handle.start:
        widget.onStartMoved(position);
      case _Handle.end:
        widget.onEndMoved(position);
    }
  }

  void _endDrag() {
    HapticFeedback.selectionClick();
    widget.onDragEnd();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final startX = _toX(widget.trim.start, width);
        final endX = _toX(widget.trim.end, width);

        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onHorizontalDragStart: (details) =>
              _startDrag(details.localPosition.dx, width),
          onHorizontalDragUpdate: (details) =>
              _moveDrag(details.localPosition.dx, width),
          onHorizontalDragEnd: (_) => _endDrag(),
          onHorizontalDragCancel: _endDrag,
          child: SizedBox(
            height: AppSizes.timelineHeight,
            child: Stack(
              children: [
                Positioned.fill(child: _FrameStrip(frames: widget.frames)),
                _Shade(left: 0, width: startX),
                _Shade(left: endX, width: width - endX),
                ValueListenableBuilder(
                  valueListenable: widget.video,
                  builder: (context, value, child) => Positioned(
                    left: _toX(
                      value.position,
                      width,
                    ).clamp(startX, endX - AppSizes.playheadWidth),
                    top: 0,
                    bottom: 0,
                    width: AppSizes.playheadWidth,
                    child: child!,
                  ),
                  child: const ColoredBox(color: AppColors.textPrimary),
                ),
                Positioned(
                  left: startX,
                  width: endX - startX,
                  top: 0,
                  bottom: 0,
                  child: const _TrimFrame(),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _FrameStrip extends StatelessWidget {
  const _FrameStrip({required this.frames});

  final List<Uint8List?> frames;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppSizes.radius),
      child: ColoredBox(
        color: AppColors.surface,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (
              var index = 0;
              index < AppConfig.instance.timelineFrameCount;
              index++
            )
              Expanded(
                child: AnimatedSwitcher(
                  duration: AppMotion.standard,
                  switchInCurve: AppMotion.curve,
                  layoutBuilder: (current, previous) => Stack(
                    fit: StackFit.expand,
                    children: [...previous, ?current],
                  ),
                  child: _frameAt(index),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget? _frameAt(int index) {
    final bytes = index < frames.length ? frames[index] : null;
    if (bytes == null) return null;
    return Image.memory(bytes, fit: BoxFit.cover, gaplessPlayback: true);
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
  const _TrimFrame();

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppSizes.radius),
        border: const Border.symmetric(
          horizontal: BorderSide(
            color: AppColors.accent,
            width: AppSizes.trimBorder,
          ),
          vertical: BorderSide(
            color: AppColors.accent,
            width: AppSizes.trimHandleWidth,
          ),
        ),
      ),
    );
  }
}
