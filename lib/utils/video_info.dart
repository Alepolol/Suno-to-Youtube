// The small grey line under each video in My videos.

const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

/// e.g. "2 Jan, 3:05 PM · 48 MB"
String videoInfoLine(DateTime made, int bytes) {
  final h = made.hour % 12 == 0 ? 12 : made.hour % 12;
  final m = made.minute.toString().padLeft(2, '0');
  final ampm = made.hour < 12 ? 'AM' : 'PM';
  return '${made.day} ${_months[made.month - 1]}, $h:$m $ampm · ${sizeLabel(bytes)}';
}

/// "850 KB", "48 MB", "1.2 GB"
String sizeLabel(int bytes) {
  const kb = 1024, mb = kb * 1024, gb = mb * 1024;
  if (bytes >= gb) return '${(bytes / gb).toStringAsFixed(1)} GB';
  if (bytes >= mb) return '${(bytes / mb).round()} MB';
  return '${(bytes / kb).ceil()} KB';
}
