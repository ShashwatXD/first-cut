import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../design/design.dart';
import '../../providers/providers.dart';
import '../../widgets/widgets.dart';

/// The first frame of the picked video. A tap takes the video out again.
class PickedVideoTile extends ConsumerWidget {
  const PickedVideoTile({
    super.key,
    required this.videoPath,
    required this.onRemove,
  });

  final String videoPath;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final frame = ref.watch(firstFrameProvider(videoPath));
    return FocusIn(
      child: Pressable(
        label: 'Remove video',
        onTap: onRemove,
        child: Container(
          width: AppSizes.pickTileWidth,
          height: AppSizes.pickTileHeight,
          clipBehavior: Clip.antiAlias,
          foregroundDecoration: BoxDecoration(
            border: Border.all(color: AppColors.cardOutline),
            borderRadius: BorderRadius.circular(AppSizes.radius),
          ),
          decoration: BoxDecoration(
            color: AppColors.surfaceRaised,
            borderRadius: BorderRadius.circular(AppSizes.radius),
          ),
          child: Stack(
            fit: StackFit.expand,
            children: [
              switch (frame) {
                AsyncLoading() => const Center(child: AppLoader()),
                AsyncData(value: final jpeg?) => Image.memory(
                  jpeg,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => const _FilmIcon(),
                ),
                _ => const _FilmIcon(),
              },
              const Align(alignment: Alignment.topRight, child: _RemoveMark()),
            ],
          ),
        ),
      ),
    );
  }
}

class _FilmIcon extends StatelessWidget {
  const _FilmIcon();

  @override
  Widget build(BuildContext context) => const Icon(
    AppIcons.film,
    size: AppSizes.pickTileIcon,
    color: AppColors.textSecondary,
  );
}

class _RemoveMark extends StatelessWidget {
  const _RemoveMark();

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.all(AppSpacing.tiny),
      padding: const EdgeInsets.all(AppSizes.removeMarkInset),
      decoration: const BoxDecoration(
        color: AppColors.previewShade,
        shape: BoxShape.circle,
      ),
      child: const Icon(
        AppIcons.close,
        size: AppSizes.removeMark,
        color: AppColors.textPrimary,
      ),
    );
  }
}
