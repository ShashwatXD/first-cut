import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

final videoPickerProvider = Provider<VideoPicker>((ref) => VideoPicker());

class VideoPicker {
  final ImagePicker _imagePicker = ImagePicker();

  Future<String?> pickFromGallery() async {
    final video = await _imagePicker.pickVideo(source: ImageSource.gallery);
    return video?.path;
  }
}
