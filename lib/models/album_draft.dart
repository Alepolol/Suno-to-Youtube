import 'package:material_ui/material_ui.dart';

import '../utils/album_timeline.dart';
import 'album_track.dart';
import 'lyric_line.dart';

/// Album mode: several songs joined into one video, with YouTube timestamps.
/// The video draft listens to this and redraws when anything changes.
class AlbumDraft extends ChangeNotifier {
  /// True when making an album instead of a single song.
  bool on = false;

  final List<AlbumTrack> tracks = [];

  /// Show each song's name on screen while it plays (Pro, like lyrics).
  bool showNames = true;

  static const maxTracks = 30;

  bool get ready => tracks.length >= 2;
  double get seconds => albumSeconds(tracks);
  String get tracklist => albumTracklist(tracks);
  List<LyricLine> get nameLines => showNames ? songNameLines(tracks) : const [];

  void setOn(bool v) {
    if (on == v) return;
    on = v;
    tracks.clear();
    notifyListeners();
  }

  void add(List<AlbumTrack> more) {
    tracks.addAll(more.take(maxTracks - tracks.length));
    notifyListeners();
  }

  void remove(int i) {
    tracks.removeAt(i);
    notifyListeners();
  }

  /// Drag-to-reorder ([to] is the final position).
  void move(int from, int to) {
    tracks.insert(to, tracks.removeAt(from));
    notifyListeners();
  }

  void rename(int i, String name) {
    final n = name.trim();
    if (n.isEmpty) return;
    tracks[i] = tracks[i].rename(n);
    notifyListeners();
  }

  void setShowNames(bool v) {
    showNames = v;
    notifyListeners();
  }

  void clear() {
    on = false;
    tracks.clear();
    notifyListeners();
  }
}
