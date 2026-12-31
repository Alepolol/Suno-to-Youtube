import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/picker_service.dart';
import '../utils/file_names.dart';
import 'album_draft.dart';
import 'frame_options.dart';
import 'lyric_line.dart';
import '../services/lyrics/embedded_lyrics.dart';
import 'render_job.dart';
import 'style/beat_style.dart';
import 'style/video_style.dart';

/// Every choice the user has made for the video they're building.
/// Screens read from it and call its methods; it tells them when to redraw.
class VideoDraft extends ChangeNotifier {
  VideoDraft() {
    album.addListener(_albumChanged);
  }

  final title = TextEditingController();

  PickedFile? audio;

  /// Album mode (several songs in one video). See AlbumDraft.
  final album = AlbumDraft();

  bool get isAlbum => album.on;

  /// In album mode [audio] points at the first song, so the steps that
  /// need "a song" still work; the real joined track is made at render.
  void _albumChanged() {
    final first = album.tracks.isEmpty ? null : album.tracks.first;
    audio = first == null ? null : PickedFile(path: first.path, name: first.name);
    lyrics = const [];
    lyricsText = '';
    embedded = null;
    videoPath = null;
    shortsPath = null;
    notifyListeners();
  }

  /// First photo is the cover. More photos (Pro) make a slideshow.
  final List<PickedFile> images = [];

  VideoShape shape = VideoShape.original;
  FitStyle fit = FitStyle.blur;

  // Pro extras
  bool waveform = false;
  List<LyricLine> lyrics = const [];

  /// The chosen look. Remembered between videos and app opens.
  VideoStyle style = const VideoStyle();
  static const _styleKey = 'video_style';

  /// Loads the last used style (call once at start).
  Future<void> loadStyle() async {
    final prefs = await SharedPreferences.getInstance();
    style = VideoStyle.decode(prefs.getString(_styleKey));
    zoom = prefs.getBool(_zoomKey) ?? false;
    titleCard = prefs.getBool(_titleKey) ?? false;
    beat = BeatStyle.fromName(prefs.getString(_beatKey));
    notifyListeners();
  }

  void setStyle(VideoStyle v) {
    style = v;
    notifyListeners();
    SharedPreferences.getInstance().then((p) => p.setString(_styleKey, v.encode()));
  }
  String lyricsText = '';

  /// Where the finished video is, or null if it needs (re)making.
  String? videoPath;

  static const maxPhotos = 10;

  PickedFile? get cover => images.isEmpty ? null : images.first;

  String get cleanTitle {
    final t = title.text.trim();
    if (t.isNotEmpty) return t;
    final a = audio;
    return a == null ? '' : titleFromFileName(a.name);
  }

  /// Where the Shorts version is, or null if not made (or out of date).
  String? shortsPath;

  /// Any change means the old video is out of date.
  void _changed() {
    videoPath = null;
    shortsPath = null;
    notifyListeners();
  }

  void setShorts(String? path) {
    shortsPath = path;
    notifyListeners();
  }

  void setAudio(PickedFile file) {
    audio = file;
    title.text = titleFromFileName(file.name);
    // New song = old lyrics and timings no longer fit.
    lyrics = const [];
    lyricsText = '';
    embedded = null;
    _changed();
  }

  /// Lyrics found inside the song file (Suno puts them there), if any.
  EmbeddedLyrics? embedded;

  void setEmbedded(EmbeddedLyrics? e) {
    embedded = e;
    _changed();
  }

  /// True when the background is video clips instead of photos.
  bool get isVideo => cover?.isVideo ?? false;

  void setCover(PickedFile file) {
    // Photos and videos don't mix: switching kind drops the extras.
    if (images.isNotEmpty && images.first.isVideo != file.isVideo) images.removeRange(1, images.length);
    if (images.isEmpty) {
      images.add(file);
    } else {
      images[0] = file;
    }
    _changed();
  }

  void addPhoto(PickedFile file) {
    if (images.length >= maxPhotos) return;
    if (file.isVideo != isVideo) return; // photos and videos don't mix
    images.add(file);
    _changed();
  }

  void removePhoto(int index) {
    if (index <= 0 || index >= images.length) return; // cover stays
    images.removeAt(index);
    _changed();
  }

  void setShape(VideoShape v) {
    shape = v;
    _changed();
  }

  void setFit(FitStyle v) {
    fit = v;
    _changed();
  }

  void setWaveform(bool v) {
    waveform = v;
    _changed();
  }

  /// Pro switches that people tend to keep on, so they're remembered
  /// between videos and app opens. Off by default: for free users each
  /// one would use up a free Pro video.
  bool zoom = false;
  bool titleCard = false;
  static const _zoomKey = 'opt_zoom', _titleKey = 'opt_title_card';

  void setZoom(bool v) {
    zoom = v;
    _changed();
    SharedPreferences.getInstance().then((p) => p.setBool(_zoomKey, v));
  }

  /// Picture moves with the beat (Pro). Null = off. Remembered like zoom.
  BeatStyle? beat;
  static const _beatKey = 'opt_beat';

  void setBeat(BeatStyle? v) {
    beat = v;
    _changed();
    SharedPreferences.getInstance().then((p) => v == null ? p.remove(_beatKey) : p.setString(_beatKey, v.name));
  }

  void setTitleCard(bool v) {
    titleCard = v;
    _changed();
    SharedPreferences.getInstance().then((p) => p.setBool(_titleKey, v));
  }

  void setLyrics(String text, List<LyricLine> timed) {
    lyricsText = text;
    lyrics = timed;
    _changed();
  }

  void setVideo(String? path) {
    videoPath = path;
    shortsPath = null; // a new main video means a new Shorts too
    notifyListeners();
  }

  /// New song, same look: clears the song, its title and lyrics, keeps the
  /// cover(s), layout, extras and style. For making a whole album in a row.
  void resetKeepLook() {
    if (album.on) album.tracks.clear();
    audio = null;
    title.clear();
    lyrics = const [];
    lyricsText = '';
    embedded = null;
    videoPath = null;
    shortsPath = null;
    notifyListeners();
  }

  /// Clear everything for a brand-new video.
  void reset() {
    album.clear();
    audio = null;
    images.clear();
    title.clear();
    waveform = false;
    lyrics = const [];
    lyricsText = '';
    embedded = null;
    videoPath = null;
    shortsPath = null;
    notifyListeners();
  }

  /// The recipe for the video maker. Pro extras only apply if [isPro].
  RenderJob toJob({required bool isPro}) => RenderJob(
        audioPath: audio!.path,
        imagePaths: isVideo
            ? [images.first.stillPath] // sizes the frame; plain video = this still
            : isPro
                ? images.map((e) => e.path).toList()
                : [images.first.path],
        backgroundVideos: isVideo && isPro ? images.map((e) => e.path).toList() : const [],
        title: cleanTitle,
        shape: shape,
        fit: fit,
        // Sound wave and title card are free for everyone.
        waveform: waveform,
        zoom: isPro && zoom && !isVideo, // a video already moves
        beat: isPro ? beat : null,
        titleCard: titleCard,
        // Album: song names are drawn like lyrics (Pro).
        lyrics: !isPro ? const [] : (isAlbum ? album.nameLines : lyrics),
        style: isPro ? style : const VideoStyle(),
        albumTracks: isAlbum ? [for (final t in album.tracks) t.path] : const [],
        albumSeconds: isAlbum ? album.seconds : 0,
      );

  @override
  void dispose() {
    title.dispose();
    album.removeListener(_albumChanged);
    album.dispose();
    super.dispose();
  }
}
