/// A video that Gemini already has. Google deletes it after 48 hours.
class UploadedVideo {
  const UploadedVideo({required this.uri, required this.mimeType});

  final String uri;
  final String mimeType;

  Map<String, Object> toJson() => {
    'type': 'video',
    'uri': uri,
    'mime_type': mimeType,
  };
}
