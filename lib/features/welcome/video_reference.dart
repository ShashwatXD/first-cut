import 'package:flutter/material.dart';

import '../../design/design.dart';

enum ReferenceSource {
  youTube(
    'YouTube link',
    icon: Icons.smart_display,
    colors: AppColors.youTube,
    hosts: ['youtube.com', 'youtu.be'],
  ),
  tikTok(
    'TikTok link',
    icon: Icons.tiktok,
    colors: AppColors.tikTok,
    hosts: ['tiktok.com'],
  ),
  instagram(
    'Instagram link',
    icon: Icons.camera_alt_outlined,
    colors: AppColors.instagram,
    hosts: ['instagram.com'],
  ),
  phone(
    'Video',
    icon: Icons.movie_outlined,
    colors: AppColors.phoneVideo,
    hosts: [],
  );

  const ReferenceSource(
    this.label, {
    required this.icon,
    required this.colors,
    required this.hosts,
  });

  final String label;
  final IconData icon;
  final List<Color> colors;
  final List<String> hosts;

  static Iterable<ReferenceSource> get links =>
      values.where((source) => source.hosts.isNotEmpty);
}

/// A video whose style the user likes: a link, or a file on the phone.
class VideoReference {
  const VideoReference({
    required this.source,
    required this.location,
    required this.name,
  });

  VideoReference.fromFile(String path)
    : source = ReferenceSource.phone,
      location = path,
      name = Uri.file(path).pathSegments.last;

  /// Null if the text is not a link to a site that we know.
  static VideoReference? fromLink(String text) {
    final link = text.trim();
    final uri = Uri.tryParse(link.contains('://') ? link : 'https://$link');
    if (uri == null || uri.pathSegments.join().isEmpty) return null;
    for (final source in ReferenceSource.links) {
      final isKnown = source.hosts.any(
        (host) => uri.host == host || uri.host.endsWith('.$host'),
      );
      if (isKnown) {
        return VideoReference(
          source: source,
          location: uri.toString(),
          name: source.label,
        );
      }
    }
    return null;
  }

  final ReferenceSource source;
  final String location;
  final String name;
}
