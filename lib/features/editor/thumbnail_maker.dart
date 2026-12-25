import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../design/design.dart';
import '../../providers/providers.dart';
import '../../widgets/widgets.dart';
import 'prompt_error_card.dart';
import 'prompt_errors.dart';
import 'time_text.dart';

/// Asks the AI for the best frame of the finished cut.
class ThumbnailMaker extends ConsumerWidget {
  const ThumbnailMaker({
    super.key,
    required this.videoPath,
    required this.timeline,
    required this.onOpenSettings,
  });

  final String videoPath;
  final Timeline timeline;
  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    void make() {
      HapticFeedback.selectionClick();
      ref.read(thumbnailProvider(videoPath).notifier).make(timeline);
    }

    return switch (ref.watch(thumbnailProvider(videoPath))) {
      AsyncLoading() => const SizedBox(
        height: AppSizes.chipHeight,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: AppSpacing.small,
          children: [
            AppLoader(),
            Text('Choosing the best frame', style: AppTypography.time),
          ],
        ),
      ),
      AsyncError(:final error) => PromptErrorCard(
        error: promptErrorOf(error),
        onRetry: make,
        onOpenSettings: onOpenSettings,
      ),
      AsyncData(value: final thumbnail?) => _Thumbnail(thumbnail: thumbnail),
      _ => TapChip(
        icon: AppIcons.sparkle,
        label: 'Make a thumbnail',
        onTap: make,
      ),
    };
  }
}

class _Thumbnail extends StatelessWidget {
  const _Thumbnail({required this.thumbnail});

  final PickedThumbnail thumbnail;

  String get _title => 'Thumbnail from ${clockTime(thumbnail.frame.time)}';

  void _open(BuildContext context) => showAppModal<void>(
    context,
    builder: (_) => AppModal(
      title: _title,
      detail: thumbnail.reason,
      actions: const [],
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight:
              MediaQuery.sizeOf(context).height * AppSizes.openImageShare,
        ),
        child: _image(BoxFit.contain),
      ),
    ),
  );

  Widget _image(BoxFit fit) => ClipRRect(
    borderRadius: BorderRadius.circular(AppSizes.radius),
    child: Image.memory(
      thumbnail.frame.jpeg,
      fit: fit,
      errorBuilder: (_, _, _) => const Icon(AppIcons.film),
    ),
  );

  @override
  Widget build(BuildContext context) {
    return FocusIn(
      child: Row(
        spacing: AppSpacing.medium,
        children: [
          Pressable(
            label: 'Open the thumbnail',
            onTap: () => _open(context),
            child: SizedBox.square(
              dimension: AppSizes.thumbnail,
              child: _image(BoxFit.cover),
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: AppSpacing.tiny,
              children: [
                Text(_title, style: AppTypography.chip),
                Text(thumbnail.reason, style: AppTypography.time),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
