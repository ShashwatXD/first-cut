import 'package:flutter/material.dart';

import '../../design/design.dart';

typedef DrawerItem = ({String label, IconData icon});

abstract final class DrawerConstants {
  static const appName = 'First Cut';
  static const notifications = 'Notifications';
  static const close = 'Close menu';
  static const noChats = 'No projects yet';
  static const untitled = 'Untitled project';
  static const shownChats = 1;
  static const settings = 'Settings';
  static const logOut = 'Log out';

  static const DrawerItem workspace = (
    label: 'Personal',
    icon: AppIcons.upDown,
  );
  static const DrawerItem home = (label: 'Home', icon: AppIcons.home);
  static const DrawerItem newProject = (
    label: 'New project',
    icon: AppIcons.newProject,
  );
  static const DrawerItem projects = (
    label: 'Projects',
    icon: AppIcons.projects,
  );
  static const DrawerItem skills = (label: 'Skills', icon: AppIcons.skills);
  static const DrawerItem connectors = (
    label: 'Connectors',
    icon: AppIcons.connectors,
  );
  static const DrawerItem help = (label: 'Need any help?', icon: AppIcons.chat);
}
