import 'package:flutter/material.dart';

import '../../design/design.dart';
import '../../widgets/widgets.dart';
import 'settings_constants.dart';
import 'settings_widgets.dart';

class NotificationsSection extends StatefulWidget {
  const NotificationsSection({super.key});

  @override
  State<NotificationsSection> createState() => _NotificationsSectionState();
}

class _NotificationsSectionState extends State<NotificationsSection>
    with AutomaticKeepAliveClientMixin {
  final Set<NotificationTopic> _mutedTopics = {};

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
            AppRow(
              title: 'Free',
              detail: 'There is no paid plan yet',
              trailing: AppButton(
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
            AppRow(
              leading: Icon(AppIcons.receipt, color: AppColors.textSecondary),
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
            AppRow(
              leading: const Icon(
                AppIcons.personAdd,
                color: AppColors.textPrimary,
              ),
              title: 'Just you for now',
              detail: 'Share footage and cuts',
              trailing: AppButton(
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
