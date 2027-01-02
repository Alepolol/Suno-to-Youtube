import 'dart:io';

import 'package:path_provider/path_provider.dart';

import '../utils/file_names.dart';

/// One finished video the app is keeping for you.
class SavedVideo {
  const SavedVideo({required this.path, required this.title, required this.made, required this.bytes});

  final String path;

  /// From the file name, e.g. "My Song" or "My Song (2)".
  final String title;
  final DateTime made;
  final int bytes;
}

/// Finished videos live in the app's own "files" folder (files/videos),
/// the one the share code can hand to YouTube. They stay there until you
/// delete them in My videos (or uninstall the app). Nothing here deletes
/// a video on its own.
class MyVideos {
  static Future<Directory> folder() async {
    final dir = await getApplicationSupportDirectory();
    final folder = Directory('${dir.path}/videos');
    await folder.create(recursive: true);
    return folder;
  }

  static Future<List<SavedVideo>> list() async => listVideosIn(await folder());

  /// Moves a just-finished video from the scratch folder into files/videos
  /// and returns where it now is. Never replaces an older video with the
  /// same song name: the new one becomes "Title (2).mp4" and so on.
  static Future<String> keep(String madePath, String title) async {
    final dir = await folder();
    final target = freeVideoPath(dir.path, title, (p) => File(p).existsSync());
    return moveFile(madePath, target);
  }

  static Future<void> delete(SavedVideo video) async {
    final f = File(video.path);
    if (await f.exists()) await f.delete();
  }
}

/// Every .mp4 in [dir], newest first. Files that can't be read are skipped.
Future<List<SavedVideo>> listVideosIn(Directory dir) async {
  final found = <SavedVideo>[];
  if (!await dir.exists()) return found;
  await for (final f in dir.list()) {
    if (f is! File || extensionOf(f.path) != 'mp4') continue;
    try {
      final stat = await f.stat();
      final name = f.uri.pathSegments.last;
      found.add(SavedVideo(path: f.path, title: titleFromFileName(name), made: stat.modified, bytes: stat.size));
    } catch (_) {}
  }
  found.sort((a, b) => b.made.compareTo(a.made));
  return found;
}

/// "folder/Title.mp4", or "Title (2).mp4", "Title (3).mp4"... if taken.
String freeVideoPath(String folder, String title, bool Function(String path) taken) {
  final name = safeFileName(title);
  var path = '$folder/$name.mp4';
  for (var n = 2; taken(path); n++) {
    path = '$folder/$name ($n).mp4';
  }
  return path;
}

/// Renames [from] to [to]; if that can't be done in one go (different
/// storage), copies it and then deletes the original.
Future<String> moveFile(String from, String to) async {
  final src = File(from);
  try {
    await src.rename(to);
  } on FileSystemException {
    await src.copy(to);
    await src.delete();
  }
  return to;
}
