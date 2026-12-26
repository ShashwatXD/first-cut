/// How a part follows the part before it.
enum PartTransition {
  none('none'),
  fadeBlack('fade_black'),
  flashWhite('flash_white');

  const PartTransition(this.id);

  /// An unknown name throws, so the AI gets a second try.
  factory PartTransition.fromId(Object? id) => id == null
      ? none
      : values.firstWhere(
          (transition) => transition.id == id,
          orElse: () => throw FormatException('Not a transition', id),
        );

  final String id;
}
