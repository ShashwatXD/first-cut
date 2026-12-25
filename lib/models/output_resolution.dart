enum OutputResolution {
  low('360p'),
  sd('480p'),
  hd('720p'),
  fullHd('1080p'),
  quadHd('2K'),
  ultraHd('4K');

  const OutputResolution(this.label);

  static const standard = fullHd;

  final String label;

  static OutputResolution? fromLabel(Object? label) {
    for (final resolution in values) {
      if (resolution.label == label) return resolution;
    }
    return null;
  }
}
