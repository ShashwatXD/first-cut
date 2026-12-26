import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../design/design.dart';
import '../../providers/providers.dart';
import '../../widgets/widgets.dart';
import 'drawer_constants.dart';
import 'drawer_tile.dart';

class ProjectsSection extends ConsumerStatefulWidget {
  const ProjectsSection({
    super.key,
    required this.onOpenChat,
    required this.onNewProject,
  });

  final ValueChanged<Chat> onOpenChat;
  final VoidCallback onNewProject;

  @override
  ConsumerState<ProjectsSection> createState() => _ProjectsSectionState();
}

class _ProjectsSectionState extends ConsumerState<ProjectsSection> {
  bool _isOpen = true;

  void _toggle() {
    HapticFeedback.selectionClick();
    setState(() => _isOpen = !_isOpen);
  }

  @override
  Widget build(BuildContext context) {
    final chats = ref.watch(chatsProvider);
    return Column(
      children: [
        DrawerTile.icon(
          icon: DrawerConstants.projects.icon,
          label: DrawerConstants.projects.label,
          onTap: _toggle,
        ),
        SettleSize(
          duration: AppMotion.standard,
          child: Padding(
            padding: const EdgeInsets.only(left: AppSpacing.large),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_isOpen)
                  DrawerTile.icon(
                    icon: DrawerConstants.newProject.icon,
                    label: DrawerConstants.newProject.label,
                    isLit: true,
                    onTap: widget.onNewProject,
                  ),
                if (_isOpen && chats.isEmpty)
                  Padding(
                    padding: const EdgeInsets.all(AppSpacing.medium),
                    child: Text(
                      DrawerConstants.noChats,
                      style: Theme.of(context).textTheme.labelMedium,
                    ),
                  ),
                if (_isOpen)
                  for (final chat in chats.take(DrawerConstants.shownChats))
                    DrawerTile.icon(
                      icon: AppIcons.chat,
                      label: chat.title ?? DrawerConstants.untitled,
                      isLit: true,
                      onTap: () => widget.onOpenChat(chat),
                    ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
