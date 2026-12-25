import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../design/design.dart';
import '../../providers/providers.dart';
import '../../widgets/widgets.dart';
import 'reference_icon.dart';

class ReferenceModal extends ConsumerStatefulWidget {
  const ReferenceModal({super.key});

  @override
  ConsumerState<ReferenceModal> createState() => _ReferenceModalState();
}

class _ReferenceModalState extends ConsumerState<ReferenceModal> {
  final _linkField = TextEditingController();
  VideoReference? _file;
  bool _isPicking = false;
  bool _hasPickFailed = false;

  @override
  void dispose() {
    _linkField.dispose();
    super.dispose();
  }

  Future<void> _chooseFile() async {
    setState(() {
      _isPicking = true;
      _hasPickFailed = false;
    });
    try {
      final path = await ref.read(videoPickerProvider).pickFromGallery();
      if (!mounted || path == null) return;
      _linkField.clear();
      setState(() => _file = VideoReference.fromFile(path));
    } on PlatformException {
      if (mounted) setState(() => _hasPickFailed = true);
    } finally {
      if (mounted) setState(() => _isPicking = false);
    }
  }

  void _add(VideoReference? reference) {
    if (reference == null) return;
    HapticFeedback.selectionClick();
    Navigator.pop(context, reference);
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder(
      valueListenable: _linkField,
      builder: (context, link, _) {
        final hasLink = link.text.trim().isNotEmpty;
        final reference = hasLink ? VideoReference.fromLink(link.text) : _file;
        return AppModal(
          title: 'Add a reference',
          detail: 'A video whose style you like. The cut does not use it yet.',
          actions: [
            AppButton(
              label: 'Add to prompt',
              isMain: true,
              onTap: reference == null ? null : () => _add(reference),
            ),
          ],
          child: Column(
            spacing: AppSpacing.medium,
            children: [
              AppTextField(
                controller: _linkField,
                hint: 'Paste a link',
                leading: const _LinkSources(),
                error: hasLink && reference == null
                    ? 'Use a YouTube, TikTok or Instagram link.'
                    : null,
                keyboardType: TextInputType.url,
                onSubmitted: () => _add(reference),
              ),
              const _OrLine(),
              _filePicker(),
            ],
          ),
        );
      },
    );
  }

  Widget _filePicker() {
    return DashedBox(
      child: AppRow(
        title: _file?.name ?? 'Choose a video',
        detail: _hasPickFailed
            ? FeedbackConstants.galleryFailed
            : 'From your phone',
        leading: const Icon(
          AppIcons.upload,
          size: AppSizes.pickTileIcon,
          color: AppColors.textPrimary,
        ),
        trailing: AppButton(
          label: _file == null ? 'Choose' : 'Change',
          onTap: _isPicking ? null : _chooseFile,
        ),
      ),
    );
  }
}

class _LinkSources extends StatelessWidget {
  const _LinkSources();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.medium),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final source in ReferenceSource.links)
            Align(
              widthFactor: AppSizes.referenceOverlap,
              child: ReferenceIcon(source: source),
            ),
        ],
      ),
    );
  }
}

class _OrLine extends StatelessWidget {
  const _OrLine();

  @override
  Widget build(BuildContext context) {
    const line = Expanded(child: Divider(color: AppColors.cardOutline));
    return Row(
      spacing: AppSpacing.medium,
      children: [
        line,
        Text('or', style: Theme.of(context).textTheme.labelMedium),
        line,
      ],
    );
  }
}
