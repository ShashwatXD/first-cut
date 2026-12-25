import 'package:flutter/material.dart';

import '../../design/design.dart';
import '../../providers/providers.dart';

extension HeardFromIcon on HeardFrom {
  IconData get icon => switch (this) {
    HeardFrom.socialMedia => AppIcons.share,
    HeardFrom.community => AppIcons.chat,
    HeardFrom.aiTools => AppIcons.sparkle,
    HeardFrom.friend => AppIcons.people,
    HeardFrom.google => AppIcons.search,
    HeardFrom.newsletter => AppIcons.mail,
    HeardFrom.productHunt => AppIcons.rocket,
    HeardFrom.other || HeardFrom.otherAiTool => AppIcons.help,
    HeardFrom.gemini ||
    HeardFrom.chatGpt ||
    HeardFrom.claude ||
    HeardFrom.perplexity => AppIcons.sparkle,
  };
}

extension UserRoleIcon on UserRole {
  IconData get icon => switch (this) {
    UserRole.founder => AppIcons.rocket,
    UserRole.marketer => AppIcons.megaphone,
    UserRole.creator => AppIcons.brush,
    UserRole.product => AppIcons.grid,
    UserRole.engineer => AppIcons.code,
    UserRole.designer => AppIcons.palette,
    UserRole.student => AppIcons.graduate,
    UserRole.other => AppIcons.help,
  };
}

extension VideoKindIcon on VideoKind {
  IconData get icon => switch (this) {
    VideoKind.explainer => AppIcons.idea,
    VideoKind.montage => AppIcons.film,
    VideoKind.vlog => AppIcons.video,
    VideoKind.talkingHead => AppIcons.microphone,
    VideoKind.productDemo => AppIcons.screen,
    VideoKind.podcastClips => AppIcons.waveform,
    VideoKind.launchVideo => AppIcons.rocket,
    VideoKind.promo => AppIcons.megaphone,
    VideoKind.somethingElse => AppIcons.help,
  };
}
