import 'package:file_picker/file_picker.dart';

import '../utils/file_names.dart';

/// A file the user picked: where it sits on the phone and its name.
class PickedFile {
  const PickedFile({required this.path, required this.name, this.previewPath});
  final String path;
  final String name;

  /// For a video: one still frame from it, used wherever a picture is
  /// needed (previews, the style screen, sizing the frame).
  final String? previewPath;

  bool get isVideo => isVideoFile(name) || isVideoFile(path);

  /// A picture to show for this file (the file itself, or the video's frame).
  String get stillPath => previewPath ?? path;

  PickedFile withPreview(String still) => PickedFile(path: path, name: name, previewPath: still);
}

/// Opens the phone's file picker for songs and cover images.
class PickerService {
  /// Lets the user choose several songs at once (album mode).
  static Future<List<PickedFile>> pickAudios() async {
    final files = await FilePicker.pickFiles(type: FileType.audio);
    return [
      for (final f in files)
        if (f.path != null) PickedFile(path: f.path!, name: f.name),
    ];
  }

  /// Lets the user choose a song (MP3, WAV, M4A...). Null if they cancel.
  static Future<PickedFile?> pickAudio() => _pick(FileType.audio);

  /// Lets the user choose a cover: a photo, or a video (Pro) that plays
  /// behind the song. Null if they cancel.
  static Future<PickedFile?> pickCover() => _pick(FileType.media);

  /// Lets the user choose a video clip (more clips). Null if they cancel.
  static Future<PickedFile?> pickVideo() => _pick(FileType.video);

  /// Lets the user choose a photo (slideshow). Null if they cancel.
  static Future<PickedFile?> pickImage() => _pick(FileType.image);

  static Future<PickedFile?> _pick(FileType type) async {
    final file = await FilePicker.pickFile(type: type);
    final path = file?.path;
    if (file == null || path == null) return null;
    return PickedFile(path: path, name: file.name);
  }
}
