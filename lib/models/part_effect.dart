/// The look of one part. [matrix] turns red, green and blue into the new ones,
/// one row for each. The preview and both exporters use the same numbers.
enum PartEffect {
  none('none', [1, 0, 0, 0, 1, 0, 0, 0, 1]),
  blackAndWhite('black_and_white', [
    0.299, 0.587, 0.114, //
    0.299, 0.587, 0.114, //
    0.299, 0.587, 0.114,
  ]),
  warm('warm', [1.12, 0, 0, 0, 1, 0, 0, 0, 0.82]),
  cool('cool', [0.86, 0, 0, 0, 1, 0, 0, 0, 1.14]),
  vivid('vivid', [
    1.2804, -0.2348, -0.0456, //
    -0.1196, 1.1652, -0.0456, //
    -0.1196, -0.2348, 1.3544,
  ]);

  const PartEffect(this.id, this.matrix);

  /// An unknown name throws, so the AI gets a second try.
  factory PartEffect.fromId(Object? id) => id == null
      ? none
      : values.firstWhere(
          (effect) => effect.id == id,
          orElse: () => throw FormatException('Not an effect', id),
        );

  final String id;
  final List<double> matrix;
}
