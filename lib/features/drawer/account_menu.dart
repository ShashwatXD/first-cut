import 'package:flutter/material.dart';

import '../../design/design.dart';
import '../../providers/providers.dart';
import '../../widgets/widgets.dart';
import 'drawer_constants.dart';
import 'drawer_tile.dart';

enum AccountAction { settings, logOut }

class AccountTile extends StatefulWidget {
  const AccountTile({super.key, required this.user, required this.onAction});

  final AppUser user;
  final ValueChanged<AccountAction> onAction;

  @override
  State<AccountTile> createState() => _AccountTileState();
}

class _AccountTileState extends State<AccountTile> {
  final _tileLink = LayerLink();
  bool _isOpen = false;

  Future<void> _open() async {
    setState(() => _isOpen = true);
    final action = await showAppPopover<AccountAction>(
      context,
      link: _tileLink,
      builder: (_) => _AccountMenu(user: widget.user),
    );
    if (!mounted) return;
    setState(() => _isOpen = false);
    if (action != null) widget.onAction(action);
  }

  @override
  Widget build(BuildContext context) {
    return CompositedTransformTarget(
      link: _tileLink,
      child: DrawerTile(
        leading: UserAvatar(
          name: widget.user.name,
          size: AppSizes.drawerAvatar,
        ),
        label: widget.user.name,
        hasBackground: _isOpen,
        onTap: _open,
      ),
    );
  }
}

class _AccountMenu extends StatelessWidget {
  const _AccountMenu({required this.user});

  final AppUser user;

  @override
  Widget build(BuildContext context) {
    void choose(AccountAction action) => Navigator.pop(context, action);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AppRow(
          title: user.name,
          detail: user.role?.label,
          leading: UserAvatar(name: user.name, size: AppSizes.menuAvatar),
        ),
        const Divider(height: 1, color: AppColors.cardOutline),
        Padding(
          padding: const EdgeInsets.all(AppSpacing.tiny),
          child: Column(
            children: [
              DrawerTile.icon(
                icon: AppIcons.settings,
                label: DrawerConstants.settings,
                isLit: true,
                onTap: () => choose(AccountAction.settings),
              ),
              DrawerTile.icon(
                icon: AppIcons.logOut,
                label: DrawerConstants.logOut,
                isLit: true,
                onTap: () => choose(AccountAction.logOut),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
