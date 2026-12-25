import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/models.dart';
import '../storage/preference_utils.dart';

final outputResolutionProvider =
    NotifierProvider<OutputResolutionController, OutputResolution>(
      OutputResolutionController.new,
    );

class OutputResolutionController extends Notifier<OutputResolution> {
  @override
  OutputResolution build() {
    final savedLabel = PreferenceUtils.get<String>(
      PreferenceKeys.outputResolution,
    );
    return OutputResolution.fromLabel(savedLabel) ?? OutputResolution.standard;
  }

  Future<void> choose(OutputResolution resolution) async {
    state = resolution;
    await PreferenceUtils.set(
      PreferenceKeys.outputResolution,
      resolution.label,
    );
  }
}
