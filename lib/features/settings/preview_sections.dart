import 'package:flutter/material.dart';

import '../../design/design.dart';
import '../app_feedback.dart';
import '../small_button.dart';
import 'settings_constants.dart';
import 'settings_widgets.dart';

/// The switches move, but nothing is sent or saved yet.
class NotificationsSection extends StatefulWidget {
  const NotificationsSection({super.key});

  @override
  State<NotificationsSection> createState() => _NotificationsSectionState();
}

class _NotificationsSectionState extends State<NotificationsSection>
    with AutomaticKeepAliveClientMixin {
  final Set<NotificationTopic> _mutedTopics = {};

  /// Keeps the switches as they are when the user looks at another tab.
  @override
  bool get wantKeepAlive => true;

  void _setMuted(NotificationTopic topic, bool isMuted) => setState(
    () => isMuted ? _mutedTopics.add(topic) : _mutedTopics.remove(topic),
  );

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return SettingsSection(
      title: 'Notifications',
      detail: 'Choose what you want to hear about.',
      isPreview: true,
      children: [
        SettingsGroup(
          children: [
            for (final topic in SettingsConstants.notificationTopics)
              SettingsSwitchRow(
                title: topic.title,
                detail: topic.detail,
                isOn: !_mutedTopics.contains(topic),
                onChanged: (isOn) => _setMuted(topic, !isOn),
              ),
          ],
        ),
      ],
    );
  }
}

class BillingSection extends StatelessWidget {
  const BillingSection({super.key});

  @override
  Widget build(BuildContext context) {
    return SettingsSection(
      title: 'Billing',
      detail: 'Your plan and your invoices.',
      isPreview: true,
      children: [
        SettingsGroup(
          heading: 'Plan',
          children: [
            SettingsRow(
              title: 'Free',
              detail: 'There is no paid plan yet',
              trailing: SmallButton(
                label: 'See plans',
                isMain: true,
                onTap: () => showComingSoon(context),
              ),
            ),
          ],
        ),
        const SettingsGroup(
          heading: 'Invoices',
          children: [
            SettingsRow(
              leading: Icon(
                Icons.receipt_long_outlined,
                color: AppColors.textSecondary,
              ),
              title: 'No invoices',
              detail: 'They will show up here',
            ),
          ],
        ),
      ],
    );
  }
}

class TeamSection extends StatelessWidget {
  const TeamSection({super.key});

  @override
  Widget build(BuildContext context) {
    return SettingsSection(
      title: 'Team',
      detail: 'Cut together with other people.',
      isPreview: true,
      children: [
        SettingsGroup(
          children: [
            SettingsRow(
              leading: const Icon(
                Icons.person_add_alt_outlined,
                color: AppColors.textPrimary,
              ),
              title: 'Just you for now',
              detail: 'Share footage and cuts',
              trailing: SmallButton(
                label: 'Invite',
                onTap: () => showComingSoon(context),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
