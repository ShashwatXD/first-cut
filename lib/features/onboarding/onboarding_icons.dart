import 'package:flutter/material.dart';

import '../../providers/providers.dart';

extension HeardFromIcon on HeardFrom {
  IconData get icon => switch (this) {
    HeardFrom.socialMedia => Icons.share_outlined,
    HeardFrom.community => Icons.chat_bubble_outline,
    HeardFrom.aiTools => Icons.auto_awesome_outlined,
    HeardFrom.friend => Icons.people_outline,
    HeardFrom.google => Icons.search,
    HeardFrom.newsletter => Icons.mail_outline,
    HeardFrom.productHunt => Icons.rocket_launch_outlined,
    HeardFrom.other || HeardFrom.otherAiTool => Icons.help_outline,
    HeardFrom.gemini ||
    HeardFrom.chatGpt ||
    HeardFrom.claude ||
    HeardFrom.perplexity => Icons.auto_awesome_outlined,
  };
}

extension UserRoleIcon on UserRole {
  IconData get icon => switch (this) {
    UserRole.founder => Icons.rocket_launch_outlined,
    UserRole.marketer => Icons.campaign_outlined,
    UserRole.creator => Icons.brush_outlined,
    UserRole.product => Icons.grid_view_outlined,
    UserRole.engineer => Icons.code,
    UserRole.designer => Icons.palette_outlined,
    UserRole.student => Icons.school_outlined,
    UserRole.other => Icons.help_outline,
  };
}

extension VideoKindIcon on VideoKind {
  IconData get icon => switch (this) {
    VideoKind.explainer => Icons.lightbulb_outline,
    VideoKind.montage => Icons.movie_outlined,
    VideoKind.vlog => Icons.videocam_outlined,
    VideoKind.talkingHead => Icons.mic_none,
    VideoKind.productDemo => Icons.smart_display_outlined,
    VideoKind.podcastClips => Icons.graphic_eq,
    VideoKind.launchVideo => Icons.rocket_launch_outlined,
    VideoKind.promo => Icons.campaign_outlined,
    VideoKind.somethingElse => Icons.help_outline,
  };
}
