import 'package:flutter/material.dart';

import '../design/design.dart';

class AppRow extends StatelessWidget {
  const AppRow({
    super.key,
    required this.title,
    this.detail,
    this.leading,
    this.trailing,
  });

  final String title;
  final String? detail;
  final Widget? leading;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.medium),
      child: Row(
        spacing: AppSpacing.medium,
        children: [
          ?leading,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.titleMedium,
                ),
                if (detail case final detail?)
                  Text(detail, style: textTheme.labelMedium),
              ],
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}
