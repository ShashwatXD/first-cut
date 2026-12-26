import 'package:flutter/widgets.dart';

import '../../providers/providers.dart';

ColorFilter effectFilter(PartEffect effect) {
  final colors = effect.matrix;
  return ColorFilter.matrix([
    for (var row = 0; row < 3; row++) ...[
      ...colors.skip(row * 3).take(3),
      0,
      0,
    ],
    ...[0, 0, 0, 1, 0],
  ]);
}
