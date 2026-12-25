class ExportedVideo {
  const ExportedVideo({
    required this.path,
    required this.width,
    required this.height,
    required this.bytes,
    required this.canSaveToGallery,
  });

  ExportedVideo.fromJson(Map<String, dynamic> json)
    : path = json['path'] as String,
      width = json['width'] as int,
      height = json['height'] as int,
      bytes = json['bytes'] as int,
      canSaveToGallery = json['canSaveToGallery'] as bool;

  final String path;
  final int width;
  final int height;
  final int bytes;

  /// False on iOS, where the share sheet has its own "Save Video".
  final bool canSaveToGallery;
}
