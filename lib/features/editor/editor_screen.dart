import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:video_player/video_player.dart';

import '../../config/app_config.dart';
import '../../design/design.dart';
import '../../navigation/app_routes.dart';
import '../../providers/providers.dart';
import '../../storage/preference_utils.dart';
import '../footage_frame.dart';
import '../press_scale.dart';
import 'prompt_sheet.dart';
import 'shimmer.dart';
import 'trim_timeline.dart';

class EditorScreen extends ConsumerWidget {
  const EditorScreen({super.key, required this.videoPath});

  final String videoPath;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final editor = ref.watch(editorControllerProvider(videoPath));
    return Scaffold(
      backgroundColor: AppColors.editorBackground,
      appBar: AppBar(),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.medium),
          child: switch (editor) {
            AsyncError(:final error) => _EditorError(error: error),
            _ => _Editor(videoPath: videoPath, state: editor.value),
          },
        ),
      ),
    );
  }
}

/// Shows its full layout at once and fills it in when [state] is ready.
class _Editor extends ConsumerWidget {
  const _Editor({required this.videoPath, required this.state});

  final String videoPath;
  final EditorState? state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = this.state;
    final controller = ref.read(editorControllerProvider(videoPath).notifier);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: FootageFrame(
            child: AnimatedSwitcher(
              duration: AppMotion.of(context, AppMotion.standard),
              child: state == null
                  ? const SizedBox.expand()
                  : _Preview(
                      video: state.video,
                      onTap: controller.togglePlayback,
                    ),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.large),
        if (state == null)
          const _TimelinePlaceholder()
        else
          _Timeline(videoPath: videoPath, state: state, controller: controller),
        const SizedBox(height: AppSpacing.large),
        AnimatedSize(
          duration: AppMotion.of(context, AppMotion.cut),
          curve: AppMotion.settle,
          alignment: Alignment.topCenter,
          child: state != null && state.isFinished
              ? _CutResult(trim: state.trim)
              : _CutAction(
                  onDescribe: _areFramesReady(ref)
                      ? () => _openPrompt(context, ref)
                      : null,
                  onCut: state == null ? null : controller.finish,
                ),
        ),
      ],
    );
  }

  bool _areFramesReady(WidgetRef ref) {
    final trim = state?.trim;
    if (trim == null) return false;
    final frames = ref.watch(
      timelineFramesProvider((
        videoPath: videoPath,
        videoLength: trim.videoLength,
      )),
    );
    return frames.value?.length == AppConfig.instance.timelineFrameCount;
  }

  Future<void> _openPrompt(BuildContext context, WidgetRef ref) async {
    final hasKey = await ref.read(geminiKeyProvider.future) != null;
    if (!context.mounted) return;
    if (hasKey) return PromptSheet.show(context, videoPath: videoPath);
    ref.read(editorControllerProvider(videoPath).notifier).pause();
    context.push(AppRoutes.settings);
  }
}

class _Preview extends StatelessWidget {
  const _Preview({required this.video, required this.onTap});

  final VideoPlayerController video;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Center(
        child: AspectRatio(
          aspectRatio: video.value.aspectRatio,
          child: VideoPlayer(video),
        ),
      ),
    );
  }
}

class _Timeline extends ConsumerWidget {
  const _Timeline({
    required this.videoPath,
    required this.state,
    required this.controller,
  });

  final String videoPath;
  final EditorState state;
  final EditorController controller;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final trim = state.trim;
    final isFinished = state.isFinished;
    final frames = ref.watch(
      timelineFramesProvider((
        videoPath: videoPath,
        videoLength: trim.videoLength,
      )),
    );
    return Column(
      children: [
        TrimTimeline(
          video: state.video,
          trim: trim,
          frames: frames.value ?? const [],
          isCut: isFinished,
          onDragStart: controller.startDrag,
          onStartMoved: controller.moveStart,
          onEndMoved: controller.moveEnd,
          onDragEnd: controller.endDrag,
        ),
        const SizedBox(height: AppSpacing.small),
        _TimeLabels(
          start: isFinished ? Duration.zero : trim.start,
          end: isFinished ? trim.length : trim.end,
        ),
      ],
    );
  }
}

class _TimelinePlaceholder extends StatelessWidget {
  const _TimelinePlaceholder();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          height: AppSizes.timelineHeight,
          margin: const EdgeInsets.symmetric(
            horizontal: AppSizes.trimHandleWidth,
          ),
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppSizes.radius),
          ),
          child: const Shimmer(),
        ),
        const SizedBox(height: AppSpacing.small),
        const _TimeLabels(),
      ],
    );
  }
}

/// Empty until the times are known, but always the same height.
class _TimeLabels extends StatelessWidget {
  const _TimeLabels({this.start, this.end});

  final Duration? start;
  final Duration? end;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.labelMedium;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        for (final time in [start, end])
          Text(time == null ? '' : _seconds(time), style: style),
      ],
    );
  }
}

class _CutAction extends StatelessWidget {
  const _CutAction({required this.onDescribe, required this.onCut});

  final VoidCallback? onDescribe;
  final VoidCallback? onCut;

  void _cut(VoidCallback onCut) {
    HapticFeedback.heavyImpact();
    onCut();
  }

  @override
  Widget build(BuildContext context) {
    final onCut = this.onCut;
    final isFirstCutDone =
        PreferenceUtils.get<bool>(PreferenceKeys.isFirstCutDone) ?? false;
    return Column(
      children: [
        if (!isFirstCutDone) ...[
          Text(
            'Drag the edges to trim',
            style: Theme.of(context).textTheme.bodyLarge,
          ),
          const SizedBox(height: AppSpacing.medium),
        ],
        PressScale(
          child: OutlinedButton(
            onPressed: onDescribe,
            child: const Text('Describe the cut'),
          ),
        ),
        const SizedBox(height: AppSpacing.small),
        PressScale(
          child: FilledButton(
            onPressed: onCut == null ? null : () => _cut(onCut),
            child: const Text('Cut'),
          ),
        ),
      ],
    );
  }
}

class _CutResult extends StatelessWidget {
  const _CutResult({required this.trim});

  final TrimRange trim;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      children: [
        Text(
          'That is your first cut.',
          style: textTheme.headlineLarge,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: AppSpacing.small),
        Text(
          'You kept ${_seconds(trim.length)} of '
          '${_seconds(trim.videoLength)}.',
          style: textTheme.bodyLarge,
        ),
        const SizedBox(height: AppSpacing.large),
        PressScale(
          child: FilledButton(
            onPressed: () => context.go(AppRoutes.welcome),
            child: const Text('Pick another video'),
          ),
        ),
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
