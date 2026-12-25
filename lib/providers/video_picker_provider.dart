import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

final videoPickerProvider = Provider<VideoPicker>((ref) => VideoPicker());

class VideoPicker {
  final ImagePicker _imagePicker = ImagePicker();

  /// Returns the path of the chosen video, or null if the user cancelled.
  Future<String?> pickFromGallery() async {
    final video = await _imagePicker.pickVideo(source: ImageSource.gallery);
    return video?.path;
  }
}
