import 'package:flutter/material.dart';

import '../../design/design.dart';

typedef DrawerItem = ({String label, IconData icon});

abstract final class DrawerConstants {
  static const appName = 'First Cut';
  static const notifications = 'Notifications';
  static const close = 'Close menu';
  static const settings = 'Settings';
  static const logOut = 'Log out';

  static const DrawerItem workspace = (
    label: 'Personal',
    icon: AppIcons.upDown,
  );
  static const DrawerItem home = (label: 'Home', icon: AppIcons.home);
  static const DrawerItem projects = (
    label: 'Projects',
    icon: AppIcons.projects,
  );
  static const List<DrawerItem> library = [
    (label: 'Brand kits', icon: AppIcons.brandKits),
    (label: 'Skills', icon: AppIcons.skills),
    assetLibrary,
  ];
  static const DrawerItem assetLibrary = (
    label: 'Asset library',
    icon: AppIcons.images,
  );
  static const DrawerItem connectors = (
    label: 'Connectors',
    icon: AppIcons.connectors,
  );
  static const DrawerItem upgrade = (label: 'Upgrade', icon: AppIcons.upgrade);
  static const DrawerItem help = (label: 'Need any help?', icon: AppIcons.chat);
}
