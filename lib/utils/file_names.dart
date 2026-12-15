// Small helpers for turning file names into titles and safe file names.

/// "My Song (Remastered).mp3" -> "My Song (Remastered)"
String titleFromFileName(String fileName) {
  final dot = fileName.lastIndexOf('.');
  final base = dot > 0 ? fileName.substring(0, dot) : fileName;
  return base.replaceAll('_', ' ').trim();
}

/// Keeps only letters, digits, spaces, dots, dashes and underscores,
/// so the output file name never breaks the share sheet or YouTube.
String safeFileName(String title) {
  final cleaned = title.replaceAll(RegExp(r'[^\w\s.\-]', unicode: true), '');
  final trimmed = cleaned.trim();
  return trimmed.isEmpty ? 'suno_video' : trimmed;
}

/// "mp3", "wav" etc. in lowercase, or "" if there is no extension.
String extensionOf(String path) {
  final dot = path.lastIndexOf('.');
  return dot >= 0 ? path.substring(dot + 1).toLowerCase() : '';
}

/// True for the video files phones record or share (MP4, MOV, ...).
bool isVideoFile(String path) =>
    const {'mp4', 'mov', 'm4v', '3gp', 'webm', 'mkv'}.contains(extensionOf(path));
