import 'package:flutter/foundation.dart';

import 'timed_frame.dart';

@immutable
class PickedThumbnail {
  const PickedThumbnail({required this.frame, required this.reason});

  final TimedFrame frame;
  final String reason;
}
