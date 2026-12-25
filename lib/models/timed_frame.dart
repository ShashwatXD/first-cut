import 'dart:convert';
import 'dart:typed_data';

import 'edit_request_constants.dart';

class TimedFrame {
  const TimedFrame({required this.time, required this.jpeg});

  final Duration time;
  final Uint8List jpeg;

  Map<String, Object> toJson() => {
    'type': 'image',
    'mime_type': 'image/jpeg',
    'data': base64Encode(jpeg),
    'resolution': EditRequestConstants.imageResolution,
  };
}
