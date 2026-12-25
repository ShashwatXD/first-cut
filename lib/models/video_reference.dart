enum ReferenceSource {
  youTube('YouTube link', hosts: ['youtube.com', 'youtu.be']),
  tikTok('TikTok link', hosts: ['tiktok.com']),
  instagram('Instagram link', hosts: ['instagram.com']),
  phone('Video', hosts: []);

  const ReferenceSource(this.label, {required this.hosts});

  final String label;
  final List<String> hosts;

  static Iterable<ReferenceSource> get links =>
      values.where((source) => source.hosts.isNotEmpty);
}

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
