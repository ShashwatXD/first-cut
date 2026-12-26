import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../config/app_config.dart';
import '../../design/design.dart';
import 'shimmer.dart';

/// Shows the part of a video's frames that is inside [width].
class FrameStrip extends StatelessWidget {
  const FrameStrip({
    super.key,
    required this.frames,
    required this.left,
    required this.stripWidth,
    required this.width,
  });

  final List<Uint8List?> frames;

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
    return Image.memory(
      bytes,
      fit: BoxFit.fitHeight,
      repeat: ImageRepeat.repeatX,
      gaplessPlayback: true,
    );
  }
}
