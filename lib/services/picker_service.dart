import 'package:file_picker/file_picker.dart';

/// A file the user picked: where it sits on the phone and its name.
class PickedFile {
  const PickedFile({required this.path, required this.name});
  final String path;
  final String name;
}

/// Opens the phone's file picker for songs and cover images.
class PickerService {
  /// Lets the user choose a song (MP3, WAV, M4A...). Null if they cancel.
  static Future<PickedFile?> pickAudio() => _pick(FileType.audio);

  /// Lets the user choose a cover picture. Null if they cancel.
  static Future<PickedFile?> pickImage() => _pick(FileType.image);

  static Future<PickedFile?> _pick(FileType type) async {
    final file = await FilePicker.pickFile(type: type);
    final path = file?.path;
    if (file == null || path == null) return null;
    return PickedFile(path: path, name: file.name);
  }
}
