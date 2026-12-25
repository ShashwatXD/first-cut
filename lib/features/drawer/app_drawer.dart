import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../design/design.dart';
import '../../navigation/app_routes.dart';
import '../../providers/providers.dart';
import '../../widgets/widgets.dart';
import 'account_menu.dart';
import 'drawer_constants.dart';
import 'drawer_tile.dart';

class AppDrawer extends ConsumerWidget {
  const AppDrawer({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(userProvider);
    void close() => Scaffold.of(context).closeDrawer();
    void onAccountAction(AccountAction action) {
      close();
      switch (action) {
        case AccountAction.settings:
          context.push(AppRoutes.settings);
        case AccountAction.logOut:
          HapticFeedback.mediumImpact();
          ref.read(userProvider.notifier).logOut();
      }
    }

    return Drawer(
      width: AppSizes.drawerWidth,
      backgroundColor: AppColors.background,
      shape: const RoundedRectangleBorder(),
      child: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverFillRemaining(
              hasScrollBody: false,
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.small),
                child: Column(
                  children: [
                    _DrawerHeader(onClose: close),
                    const SizedBox(height: AppSpacing.medium),
                    if (user != null) _WorkspaceRow(name: user.name),
                    const SizedBox(height: AppSpacing.small),
                    _DrawerRow(
                      item: DrawerConstants.home,
                      isPicked: true,
                      onTap: close,
                    ),
                    const _DrawerRow(
                      item: DrawerConstants.projects,
                      isFaint: true,
                    ),
                    const Divider(color: AppColors.outline),
                    for (final item in DrawerConstants.library)
                      _DrawerRow(
                        item: item,
                        isFaint: item == DrawerConstants.assetLibrary,
                      ),
                    const Spacer(),
                    const SizedBox(height: AppSpacing.large),
                    const _DrawerRow(item: DrawerConstants.connectors),
                    const _DrawerRow(item: DrawerConstants.upgrade),
                    const _DrawerRow(item: DrawerConstants.help),
                    if (user != null)
                      AccountTile(user: user, onAction: onAccountAction),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DrawerHeader extends StatelessWidget {
  const _DrawerHeader({required this.onClose});

  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: AppSpacing.medium),
      child: Row(
        children: [
          Expanded(
            child: Text(
              DrawerConstants.appName,
              style: AppTypography.intro.copyWith(color: AppColors.textPrimary),
            ),
          ),
          IconButton(
            tooltip: DrawerConstants.notifications,
            onPressed: () => showComingSoon(context),
            color: AppColors.textSecondary,
            iconSize: AppSizes.drawerIcon,
            icon: const Icon(AppIcons.notifications),
          ),
          IconButton(
            tooltip: DrawerConstants.close,
            onPressed: onClose,
            color: AppColors.textSecondary,
            iconSize: AppSizes.drawerIcon,
            icon: const Icon(AppIcons.sidebar),
          ),
        ],
      ),
    );
  }
}

class _WorkspaceRow extends StatelessWidget {
  const _WorkspaceRow({required this.name});

  final String name;

  @override
  Widget build(BuildContext context) {
    return DrawerTile(
      leading: UserAvatar(
        name: name,
        size: AppSizes.drawerAvatar,
        isSquare: true,
      ),
      label: DrawerConstants.workspace.label,
      isLit: true,
      trailing: Icon(
        DrawerConstants.workspace.icon,
        size: AppSizes.smallIcon,
        color: AppColors.textSecondary,
      ),
      onTap: () => showComingSoon(context),
    );
  }
}

class _DrawerRow extends StatelessWidget {
  const _DrawerRow({
    required this.item,
    this.isPicked,
    this.isFaint = false,
    this.onTap,
  });

  final DrawerItem item;

  final bool? isPicked;
  final bool isFaint;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final isLit = isPicked ?? false;
    return DrawerTile.icon(
      icon: item.icon,
      label: item.label,
      isPicked: isPicked,
      isLit: isLit,
      isFaint: isFaint,
      hasBackground: isLit,
      onTap: onTap ?? () => showComingSoon(context),
    );
  }
}
