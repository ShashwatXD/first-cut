import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../design/design.dart';
import '../../providers/providers.dart';
import '../../widgets/widgets.dart';
import 'export_errors.dart';
import 'prompt_error_card.dart';
import 'prompt_progress.dart';

class ExportCard extends StatelessWidget {
  const ExportCard({
    super.key,
    required this.status,
    required this.length,
    required this.onRetry,
    required this.onStop,
    required this.onOpenSettings,
  });

  final ExportStatus status;
  final String length;
  final VoidCallback onRetry;
  final VoidCallback onStop;
  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context) => switch (status) {
    ExportIdle() => const SizedBox.shrink(),
    ExportRunning(:final progress) => _Running(
      progress: progress,
      onStop: onStop,
    ),
    ExportFailed(:final error) => PromptErrorCard(
      error: exportErrorOf(error),
      onRetry: onRetry,
      onOpenSettings: onOpenSettings,
    ),
    ExportDone(:final video) => _Done(video: video, length: length),
  };
}

class _Running extends StatelessWidget {
  const _Running({required this.progress, required this.onStop});

  final double progress;
  final VoidCallback onStop;

  @override
  Widget build(BuildContext context) {
    return Row(
      spacing: AppSpacing.medium,
      children: [
        const AppLoader(),
        Expanded(
          child: TextShimmer(
            child: Text(
              'Making your video ${(progress * 100).round()}%',
              style: AppTypography.chip,
            ),
          ),
        ),
        AppButton(label: 'Stop', onTap: onStop),
      ],
    );
  }
}

class _Done extends ConsumerWidget {
  const _Done({required this.video, required this.length});

  final ExportedVideo video;
  final String length;

  String get _details {
    final megabytes = (video.bytes / 1000000).toStringAsFixed(1);
    return '$length · ${video.width} × ${video.height} · $megabytes MB';
  }

  Future<void> _share(BuildContext context, VideoExporter exporter) async {
    HapticFeedback.selectionClick();
    final button = context.findRenderObject();
    try {
      await exporter.share(
        video,
        origin: button is RenderBox
            ? button.localToGlobal(Offset.zero) & button.size
            : null,
      );
    } on PlatformException {
      if (context.mounted) showMessage(context, FeedbackConstants.shareFailed);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final exporter = ref.watch(videoExporterProvider);
    return FocusIn(
      child: Column(
        spacing: AppSpacing.tiny,
        children: [
          Text(_details, style: AppTypography.time),
          Row(
            spacing: AppSpacing.small,
            children: [
              if (video.canSaveToGallery)
                Expanded(
                  child: AppButton.wide(
                    label: 'Save to phone',
                    onTap: () => runAndReport(
                      context,
                      () => exporter.saveToGallery(video),
                      doneMessage: FeedbackConstants.savedToGallery,
                    ),
                  ),
                ),
              Expanded(
                child: Builder(
                  builder: (context) => AppButton.wide(
                    label: 'Share',
                    onTap: () => _share(context, exporter),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
