enum HeardFrom {
  socialMedia('Social media'),
  community('Community'),
  aiTools('AI tools'),
  friend('Friend'),
  google('Google'),
  newsletter('Newsletter'),
  productHunt('Product Hunt'),
  other('Other'),
  gemini('Gemini', group: aiTools),
  chatGpt('ChatGPT', group: aiTools),
  claude('Claude', group: aiTools),
  perplexity('Perplexity', group: aiTools),
  otherAiTool('Other', group: aiTools);

  const HeardFrom(this.label, {this.group});

  final String label;

  /// The answer that opens this one, or null for a first answer.
  final HeardFrom? group;

  static List<HeardFrom> inGroup(HeardFrom? group) => [
    for (final source in values)
      if (source.group == group) source,
  ];
}

enum UserRole {
  founder('Founder'),
  marketer('Marketer'),
  creator('Creator'),
  product('Product'),
  engineer('Engineer'),
  designer('Designer'),
  student('Student'),
  other('Other');

  const UserRole(this.label);

  final String label;
}

enum VideoKind {
  explainer('Explainer', noun: 'explainer'),
  montage('Montage', noun: 'montage'),
  vlog('Vlog', noun: 'vlog'),
  talkingHead('Talking-head', noun: 'talking-head'),
  productDemo('Product demo', noun: 'product demo'),
  podcastClips('Podcast clips', noun: 'podcast clips'),
  launchVideo('Launch video', noun: 'launch video'),
  promo('Ad / Promo', noun: 'promo'),
  somethingElse('Something else', noun: 'video');

  const VideoKind(this.label, {required this.noun});

  final String label;

  /// Fits after "your".
  final String noun;
}

class AppUser {
  const AppUser({
    required this.name,
    this.heardFrom,
    this.role,
    this.videoKind,
  });

  /// An answer that this version does not know becomes null.
  AppUser.fromJson(Map<String, dynamic> json)
    : name = json['name'] as String,
      heardFrom = HeardFrom.values.asNameMap()[json['heardFrom']],
      role = UserRole.values.asNameMap()[json['role']],
      videoKind = VideoKind.values.asNameMap()[json['videoKind']];

  final String name;
  final HeardFrom? heardFrom;
  final UserRole? role;
  final VideoKind? videoKind;

  bool get isOnboarded =>
      heardFrom != null && role != null && videoKind != null;

  Map<String, Object?> toJson() => {
    'name': name,
    'heardFrom': heardFrom?.name,
    'role': role?.name,
    'videoKind': videoKind?.name,
  };
}
