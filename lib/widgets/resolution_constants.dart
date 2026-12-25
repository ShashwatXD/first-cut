import '../models/models.dart';

abstract final class ResolutionConstants {
  static const hints = {
    OutputResolution.low: 'Cheapest',
    OutputResolution.fullHd: 'Standard',
    OutputResolution.ultraHd: 'Sharpest',
  };
}
