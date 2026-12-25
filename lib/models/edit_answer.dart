import 'package:flutter/foundation.dart';

import 'video_edit.dart';

@immutable
class EditAnswer {
  const EditAnswer({
    required this.edit,
    this.reason = '',
    this.suggestions = const [],
  });

  final VideoEdit edit;
  final String reason;

  /// Short requests that the user can send next with one tap.
  final List<String> suggestions;
}
