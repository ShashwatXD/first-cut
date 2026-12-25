import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:video_player/video_player.dart';

import '../../config/app_config.dart';
import '../../design/design.dart';
import '../../navigation/app_routes.dart';
import '../../providers/providers.dart';
import '../../storage/preference_utils.dart';
import 'trim_timeline.dart';

class EditorScreen extends ConsumerWidget {
  const EditorScreen({super.key, required this.videoPath});

  final String videoPath;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final editor = ref.watch(editorControllerProvider(videoPath));
    return Scaffold(
      appBar: AppBar(),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.large),
          child: switch (editor) {
            AsyncData(:final value) => _Editor(
              videoPath: videoPath,
              state: value,
            ),
            AsyncError(:final error) => _EditorError(error: error),
            _ => const Center(child: CircularProgressIndicator()),
          },
        ),
      ),
    );
  }
}

class _Editor extends ConsumerWidget {
  const _Editor({required this.videoPath, required this.state});

  final String videoPath;
  final EditorState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controller = ref.read(editorControllerProvider(videoPath).notifier);
    final trim = state.trim;
    final frames = ref.watch(
      timelineFramesProvider((
        videoPath: videoPath,
        videoLength: trim.videoLength,
      )),
    );
    final textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: GestureDetector(
            onTap: controller.togglePlayback,
            child: Center(
              child: AspectRatio(
                aspectRatio: state.video.value.aspectRatio,
                child: VideoPlayer(state.video),
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.large),
        if (state.isFinished) ...[
          Text('That is your first cut.', style: textTheme.headlineLarge),
          const SizedBox(height: AppSpacing.small),
          Text(
            'You kept ${_seconds(trim.length)} of '
            '${_seconds(trim.videoLength)}.',
            style: textTheme.bodyLarge,
          ),
          const SizedBox(height: AppSpacing.large),
          FilledButton(
            onPressed: () => context.go(AppRoutes.welcome),
            child: const Text('Pick another video'),
          ),
        ] else ...[
          if (PreferenceUtils.get<bool>(PreferenceKeys.isFirstCutDone) !=
              true) ...[
            Text('Drag the edges to trim', style: textTheme.bodyLarge),
            const SizedBox(height: AppSpacing.small),
          ],
          TrimTimeline(
            video: state.video,
            trim: trim,
            frames: frames.value ?? const [],
            onDragStart: controller.startDrag,
            onStartMoved: controller.moveStart,
            onEndMoved: controller.moveEnd,
            onDragEnd: controller.endDrag,
          ),
          const SizedBox(height: AppSpacing.small),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(_seconds(trim.start), style: textTheme.labelMedium),
              Text(_seconds(trim.end), style: textTheme.labelMedium),
            ],
          ),
          const SizedBox(height: AppSpacing.large),
          FilledButton(onPressed: controller.finish, child: const Text('Cut')),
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
        FilledButton(
          onPressed: () => context.go(AppRoutes.welcome),
          child: const Text('Back'),
        ),
      ],
    );
  }
}

String _seconds(Duration duration) =>
    '${(duration.inMilliseconds / 1000).toStringAsFixed(1)}s';
