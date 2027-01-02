import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../models/video_draft.dart';
import '../services/background_render.dart';
import '../services/picker_service.dart';
import '../services/render/video_background.dart';
import '../services/pro_status.dart';
import '../services/pro_trial.dart';
import '../services/free_album.dart';
import '../services/lyrics/embedded_lyrics.dart';
import '../services/lyrics/lyrics_sync_job.dart';
import '../services/gallery_service.dart';
import '../services/share_service.dart';
import '../services/review_prompt.dart';
import '../services/step_counter.dart';
import '../services/unseen_video.dart';
import '../services/usage_limit.dart';
import '../services/video_maker.dart';
import '../models/album_track.dart';
import '../utils/file_names.dart';
import '../models/render_job.dart';
import '../services/render/ffmpeg_runner.dart';
import '../theme/brand.dart';
import '../utils/shorts_window.dart';
import '../utils/youtube_text.dart';
import '../widgets/publish/shorts_card.dart';
import '../widgets/publish/youtube_text_card.dart';
import '../widgets/style/live_preview.dart';
import '../widgets/style/style_controls.dart';
import '../utils/render_eta.dart';
import '../widgets/photo_strip.dart';
import '../widgets/extra_tile.dart';
import '../widgets/step_header.dart';
import '../widgets/tester_thanks_sheet.dart';
import '../widgets/wizard_bottom_bar.dart';
import 'lyrics/lyrics_screen.dart';
import 'preview/video_preview_screen.dart';
import 'pro/paywall_screen.dart';
import 'steps/cover_step.dart';
import '../models/style/presets.dart';
import '../models/style/beat_style.dart';
import '../widgets/style/choice_row.dart';
import 'steps/extras_step.dart';
import 'steps/publish_step.dart';
import 'steps/album_step.dart';
import 'steps/song_step.dart';
import 'tutorial/tutorial_screen.dart';
import 'videos/my_videos_screen.dart';

/// The whole app: four screens (song, cover, extras, publish), one at a time.
/// The choices themselves live in [VideoDraft]; this file moves between
/// the steps and runs the render.
class WizardScreen extends StatefulWidget {
  const WizardScreen({super.key});

  @override
  State<WizardScreen> createState() => _WizardScreenState();
}

class _WizardScreenState extends State<WizardScreen> {
  static const _headers = [
    ('Your song', 'Pick your track, or a whole album.'),
    ('Your cover', 'Pick a picture or video and how it sits in the frame.'),
    ('Extras', 'Make it a proper music video.'),
    ('Publish', 'Make the video, then slide it to YouTube.'),
  ];

  final _pages = PageController();
  final _maker = VideoMaker();
  final _draft = VideoDraft();
  final _pro = ProStatus.instance;
  final _trial = ProTrial.instance;
  final _freeAlbum = FreeAlbum.instance;
  final _sync = LyricsSyncJob.instance;
  final _steps = StepCounter.instance;

  /// Pro extras can be used: paid Pro, or a free Pro video is available.
  bool get _unlocked => _pro.isPro || _trial.available;

  /// Album mode can be used: Pro (founders too), or the free album is unused.
  bool get _albumAllowed => _freeAlbum.allowed(isPro: _pro.isPro);

  int _step = 0;
  bool _rendering = false;
  double _progress = 0;
  String _stage = '';
  String? _timeLeft;
  final _eta = RenderEta();

  /// Free videos left today. Null until loaded from the phone.
  int? _remaining;

  @override
  void initState() {
    super.initState();
    _refreshRemaining();
    _draft.loadStyle();
    _loadCredit();
    _sync.addListener(_onSyncChanged);
    // First launch: the slide tutorial, then (testers only) the
    // one-time "thank you, Pro is free" surprise.
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      await TutorialScreen.maybeShow(context);
      if (mounted) TesterThanksSheet.maybeShow(context);
      await _remindUnseen();
    });
  }

  /// If Android closed the app after a video finished and before you looked
  /// at it, say where it is. The video itself was never lost.
  Future<void> _remindUnseen() async {
    final path = await UnseenVideo.get();
    if (path == null || !mounted || _draft.videoPath != null) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('Your last video is ready in My videos.'),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 10),
        action: SnackBarAction(label: 'Open', onPressed: () => MyVideosScreen.open(context)),
      ),
    );
  }

  Future<void> _refreshRemaining() async {
    final left = await UsageLimit.remainingToday();
    if (mounted) setState(() => _remaining = left);
  }

  /// Background AI sync finished: put good timings on the video right away.
  /// Results that need fixing wait in the job (the lyrics tile says so).
  void _onSyncChanged() {
    final timed = _sync.timed;
    if (_sync.running || timed == null || _sync.struggled) return;
    if (_sync.audioPath != _draft.audio?.path) return;
    _draft.setLyrics(_sync.text, timed);
    _sync.clear();
    if (mounted) _toast('Lyrics synced ✓ ${timed.length} lines');
  }

  @override
  void dispose() {
    _sync.removeListener(_onSyncChanged);
    _pages.dispose();
    _draft.dispose();
    _about.dispose();
    super.dispose();
  }

  // ---------- moving between steps ----------

  bool get _canGoNext => switch (_step) {
    0 => _draft.isAlbum ? _draft.album.ready : _draft.audio != null,
    1 => _draft.cover != null,
    2 => true, // extras are optional
    _ => false,
  };

  void _goTo(int step) {
    FocusScope.of(context).unfocus(); // hide the keyboard
    setState(() => _step = step);
    _pages.animateToPage(step, duration: const Duration(milliseconds: 350), curve: Curves.easeOutCubic);
  }

  /// Android back button: go back a step instead of closing the app.
  void _handleBack() {
    if (!_rendering && _step > 0) _goTo(_step - 1);
  }

  // ---------- actions ----------

  Future<void> _pickAudio() async {
    final file = await PickerService.pickAudio();
    if (file == null) return;
    _sync.cancel();
    _sync.clear();
    _draft.setAudio(file);
    _steps.countOnce(CountedStep.song);
    // Suno puts the lyrics (and on newer files, their timing) inside the
    // song. Read them now so the lyrics screen can fill itself in.
    final found = await readEmbeddedLyrics(file.path);
    if (_draft.audio?.path == file.path) _draft.setEmbedded(found);
  }

  /// Album mode: pick several songs, read how long each one is, add them.
  Future<void> _addAlbumSongs() async {
    final files = await PickerService.pickAudios();
    if (files.isEmpty) return;
    _toast(files.length == 1 ? 'Reading the song...' : 'Reading ${files.length} songs...');
    final tracks = <AlbumTrack>[];
    for (final f in files) {
      final s = await FfmpegRunner.durationSeconds(f.path);
      if (s != null && s > 0) tracks.add(AlbumTrack(path: f.path, name: titleFromFileName(f.name), seconds: s));
    }
    if (tracks.length < files.length) _toast('Some files couldn\'t be read and were skipped.');
    _draft.album.add(tracks);
    if (tracks.isNotEmpty) _steps.countOnce(CountedStep.song);
  }

  Future<void> _pickCover() async {
    final file = await PickerService.pickCover();
    if (file == null) return;
    final ready = await _withStill(file);
    if (ready == null) return;
    _draft.setCover(ready);
    _steps.countOnce(CountedStep.cover);
  }

  /// Videos need one still frame for previews. Null if it can't be read.
  Future<PickedFile?> _withStill(PickedFile file) async {
    if (!file.isVideo) return file;
    _toast('Reading your video...');
    final still = await VideoBackground.grabStill(file.path);
    if (still == null) {
      _toast('Couldn\'t read that video. Try another one.');
      return null;
    }
    return file.withPreview(still);
  }

  void _openPaywall() => PaywallScreen.open(context);

  /// Adds a photo, or a video clip when the background is video.
  Future<void> _addPhoto() async {
    final video = _draft.isVideo;
    final file = video ? await PickerService.pickVideo() : await PickerService.pickImage();
    if (file == null) return;
    final ready = await _withStill(file);
    if (ready != null) _draft.addPhoto(ready);
  }

  /// True from the tap on "Make video" until it's done, so a quick double
  /// tap can't start two videos that wreck each other's files.
  bool _busy = false;

  Future<void> _render() async {
    if (_busy) return;
    _busy = true;
    try {
      await _makeVideo();
    } finally {
      _busy = false;
    }
  }

  Future<void> _makeVideo() async {
    if (_draft.audio == null || _draft.cover == null) return;
    if (_sync.running && _sync.audioPath == _draft.audio?.path) {
      _toast('Lyrics are still syncing (${_sync.status}). Give it a moment.');
      return;
    }
    final pro = _pro.isPro;
    if (!pro && await UsageLimit.remainingToday() <= 0) {
      _showLimitReached();
      return;
    }
    // Free user who already made their one free album.
    if (_draft.isAlbum && !_albumAllowed) {
      _showAlbumLocked();
      return;
    }
    // Free user with Pro extras: spend a free Pro video, or ask what to do.
    final wantsPro = _draft.toJob(isPro: true).usesPro;
    var withPro = pro;
    if (!pro && wantsPro) {
      if (_trial.available) {
        withPro = true;
      } else {
        final plain = await _askPlainOrPro();
        if (plain != true) return; // went to Pro screen, or backed out
      }
    }
    final job = _draft.toJob(isPro: withPro);
    _draft.setVideo(null);
    final path = await _runRender(job, counted: true);
    // Uses up the free album only if this album was really made.
    await _freeAlbum.afterRender(album: job.isAlbum, isPro: pro, success: path != null);
    if (path == null) return;
    _lastJob = job;
    if (!pro) {
      await UsageLimit.recordVideo();
      if (job.usesPro) await _trial.use();
      await _refreshRemaining();
    }
    _draft.setVideo(path);
    UnseenVideo.set(path).ignore();
    // Google's rating pop-up, once, after the 2nd video (not awaited).
    ReviewPrompt.instance.afterVideo().ignore();
  }

  /// The job the current video was made with (the Shorts copy its look).
  RenderJob? _lastJob;

  /// Makes the Shorts version: same look, vertical, the chorus only.
  /// Doesn't count as another video (it comes from the one just made).
  Future<void> _renderShorts() async {
    final job = _lastJob;
    if (job == null) return;
    final song = await FfmpegRunner.durationSeconds(job.audioPath);
    final w = pickShortsWindow(lyricsText: _draft.lyricsText, lines: job.lyrics, songSeconds: song);
    final shorts = job.asShorts(
      start: w.start,
      length: w.length,
      lyrics: linesForShorts(job.lyrics, w.start, w.length),
    );
    final path = await _runRender(
      shorts,
      notification: 'Making your vertical clip',
      readyTitle: 'Your vertical clip is ready 🎉',
    );
    if (path != null) {
      _draft.setShorts(path);
      UnseenVideo.set(path).ignore();
    }
  }

  /// Runs one render with progress on screen and in the notification.
  /// Returns where the video was saved, or null if it failed or was cancelled.
  /// [counted]: add it to the anonymous counter (main videos, not Shorts).
  Future<String?> _runRender(
    RenderJob job, {
    String notification = 'Making your video',
    String readyTitle = 'Your video is ready 🎉',
    bool counted = false,
  }) async {
    if (counted) _steps.count(CountedStep.renderStart);
    setState(() {
      _rendering = true;
      _progress = 0;
      _stage = 'Starting';
      _timeLeft = etaWorkingOut;
    });
    _eta.start();
    // Ongoing notification so Android keeps the render going while the
    // user is in other apps (see BackgroundRender).
    await BackgroundRender.start(title: notification);
    // Keep the screen on while it renders: phones give an open app more
    // speed, and lyric drawing needs the app on screen.
    WakelockPlus.enable().ignore();
    var ok = false, cancelled = false;
    String? made;
    try {
      final path = await _maker.make(
        job,
        onProgress: (p, stage) {
          // Rough guess from the start, sharper once the main stage runs (see RenderEta).
          if (stage != _stage && stage == VideoMaker.mainStage) _eta.startStage(p);
          final guess = _eta.label(p);
          final left = guess ?? etaWorkingOut;
          BackgroundRender.progress(p, guess == null ? stage : '$stage · $guess');
          if (mounted) {
            setState(() {
              _progress = p;
              _stage = stage;
              _timeLeft = left;
            });
          }
        },
        onNeedsApp: () => BackgroundRender.say(
          'Open the app to continue',
          'Your phone paused drawing the lyrics. Open the app and it carries on.',
        ),
      );
      ok = true;
      made = path;
    } on VideoCancelled {
      cancelled = true;
      _toast('Cancelled.');
    } on VideoFailed catch (e) {
      _showError(e.details);
    } catch (e) {
      _showError('$e');
    } finally {
      // Not awaited: if the user is in another app, this waits for them
      // to come back before clearing the notification.
      BackgroundRender.finish(ok: ok, cancelled: cancelled, okTitle: readyTitle).ignore();
      WakelockPlus.disable().ignore();
      if (mounted) setState(() => _rendering = false);
      if (counted) _steps.count(ok ? CountedStep.renderDone : (cancelled ? CountedStep.renderCancel : CountedStep.renderFail));
    }
    return made;
  }

  Future<void> _publish() => _share(_draft.videoPath, short: false);

  /// Copies the description, then opens the share menu. The description
  /// is the long one people lose when switching apps, so it's on the
  /// clipboard ready to paste in YouTube.
  Future<void> _share(String? path, {required bool short}) async {
    if (path == null) return;
    UnseenVideo.clear().ignore();
    final text = _ytText(short: short);
    await Clipboard.setData(ClipboardData(text: text.description));
    _toast('Description copied. Paste it in YouTube.');
    await ShareService.shareVideo(path, text.title);
  }

  /// Ready-made YouTube title, description and tags for this video.
  YoutubeText _ytText({bool short = false}) => buildYoutubeText(
    title: _draft.cleanTitle,
    about: _about.text,
    hasLyrics: _lastJob?.hasLyrics ?? _draft.lyrics.isNotEmpty,
    tracklist: _draft.isAlbum ? _draft.album.tracklist : '',
    short: short,
    credit: _credit,
  );

  /// What the user wrote about the song, for the YouTube description.
  final _about = TextEditingController();

  /// Whether descriptions end with a line about the app. Remembered.
  bool _credit = true;
  static const _creditKey = 'yt_credit';

  Future<void> _loadCredit() async {
    final p = await SharedPreferences.getInstance();
    if (mounted) setState(() => _credit = p.getBool(_creditKey) ?? true);
  }

  void _setCredit(bool v) {
    setState(() => _credit = v);
    SharedPreferences.getInstance().then((p) => p.setBool(_creditKey, v));
  }

  Future<void> _copy(String what, String text) async {
    await Clipboard.setData(ClipboardData(text: text));
    _toast('$what copied.');
  }

  void _preview() => _watch(_draft.videoPath);

  void _watch(String? path) {
    if (path == null) return;
    UnseenVideo.clear().ignore();
    VideoPreviewScreen.open(context, path);
  }

  bool _saving = false;

  Future<void> _saveToPhone() => _save(_draft.videoPath);

  Future<void> _save(String? path) async {
    if (path == null || _saving) return;
    UnseenVideo.clear().ignore();
    _saving = true;
    final problem = await GalleryService.saveVideo(path);
    _saving = false;
    _toast(problem ?? 'Saved to your Gallery (album "${GalleryService.album}").');
  }

  void _startOver() {
    _draft.reset();
    _about.clear();
    _lastJob = null;
    setState(() => _progress = 0);
    _goTo(0);
  }

  /// Asks before stopping a render, so a stray tap doesn't throw away
  /// minutes of work.
  Future<void> _confirmCancel() async {
    final stop = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Stop making this video?'),
        content: const Text('The progress so far will be lost and you\'ll have to start the video again.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('Stop')),
          FilledButton(onPressed: () => Navigator.pop(c, false), child: const Text('Keep going')),
        ],
      ),
    );
    if (stop == true && _rendering) _maker.cancel();
  }

  /// Next song, same cover, layout, extras and style.
  void _sameLook() {
    _draft.resetKeepLook();
    _about.clear();
    _lastJob = null;
    setState(() => _progress = 0);
    _goTo(0);
  }

  Future<void> _copyTitle() async {
    await Clipboard.setData(ClipboardData(text: _draft.cleanTitle));
    _toast('Title copied. Paste it in YouTube.');
  }

  void _toast(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg), behavior: SnackBarBehavior.floating));
  }

  /// No free Pro video left this week. Returns true = make it without the
  /// extras, false/null = don't make it now (they may have opened Pro).
  Future<bool?> _askPlainOrPro() => showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Free Pro video used'),
      content: Text(
        '${_trial.status}.\n\nMake this one as a normal picture video, or go Pro for lyrics, '
        'slideshows and styles on every video.',
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Make it plain')),
        FilledButton(
          onPressed: () {
            Navigator.pop(ctx, false);
            _openPaywall();
          },
          child: const Text('Go Pro'),
        ),
      ],
    ),
  );

  void _showLimitReached() {
    if (!mounted) return;
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Daily limit reached'),
        content: const Text(
          'You\'ve made ${UsageLimit.freePerDay} free videos today. '
          'Your limit resets at midnight, or go Pro for unlimited videos.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('OK')),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              _openPaywall();
            },
            child: const Text('See Pro'),
          ),
        ],
      ),
    );
  }

  /// Free album already made: Album mode needs Pro from now on.
  void _showAlbumLocked() {
    if (!mounted) return;
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Free album used'),
        content: const Text(
          'You\'ve made your free album. To make more albums as one video, '
          'with YouTube timestamps, go Pro. Single songs stay free.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Not now')),
          FilledButton(
            onPressed: () {
              Navigator.pop(ctx);
              _openPaywall();
            },
            child: const Text('See Pro'),
          ),
        ],
      ),
    );
  }

  void _showError(String details) {
    if (!mounted) return;
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Your video couldn't be made"),
        // Plain words for the user; the technical details are only copied
        // (to send to us), never shown.
        content: const Text(
          'Please try again. If it keeps happening, try a different song file or picture, '
          'or tap "Copy details" and send them to us so we can fix it.',
        ),
        actions: [
          TextButton(
            onPressed: () {
              Clipboard.setData(ClipboardData(text: details));
              _toast('Details copied');
            },
            child: const Text('Copy details'),
          ),
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('OK')),
        ],
      ),
    );
  }

  // ---------- screen ----------

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([_draft, _pro, _trial, _freeAlbum, _sync]),
      builder: (context, _) {
        final header = _headers[_step];
        return PopScope(
          canPop: _step == 0 && !_rendering,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) _handleBack();
          },
          child: Scaffold(
            body: DecoratedBox(
              decoration: const BoxDecoration(gradient: Brand.backgroundGlow),
              child: SafeArea(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      StepHeader(step: _step, total: _headers.length, title: header.$1, subtitle: header.$2),
                      const SizedBox(height: 24),
                      Expanded(child: _pagesView()),
                      const SizedBox(height: 12),
                      WizardBottomBar(
                        step: _step,
                        lastStep: _headers.length - 1,
                        canGoNext: _canGoNext,
                        locked: _rendering,
                        onBack: () => _goTo(_step - 1),
                        onNext: () => _goTo(_step + 1),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _pagesView() {
    final d = _draft;
    return PageView(
      controller: _pages,
      // Only the buttons move between steps, so you can't swipe past one.
      physics: const NeverScrollableScrollPhysics(),
      children: [
        SongStep(
          audio: d.audio,
          titleController: d.title,
          onPick: _pickAudio,
          onCopyTitle: _copyTitle,
          albumMode: d.isAlbum,
          onAlbumMode: (on) {
            if (on && !_albumAllowed) {
              _showAlbumLocked();
              return;
            }
            _sync.cancel();
            _sync.clear();
            d.album.setOn(on);
          },
          album: AlbumStep(album: d.album, titleController: d.title, onAdd: _addAlbumSongs),
          albumLocked: !_albumAllowed,
          albumNote: _pro.isPro ? null : _freeAlbum.status,
        ),
        CoverStep(image: d.cover, shape: d.shape, fit: d.fit, onPick: _pickCover, onShape: d.setShape, onFit: d.setFit),
        ExtrasStep(
          isPro: _unlocked,
          trialNote: _pro.isPro ? null : _trial.status,
          waveform: d.waveform,
          onWaveform: d.setWaveform,
          onLocked: _openPaywall,
          extraTiles: [
            _slideshowTile(),
            if (d.isAlbum) _albumNamesTile() else _lyricsTile(),
            if (!d.isVideo) _zoomTile(), // a video already moves
            _beatTile(),
            _titleCardTile(),
          ],
          preview: d.cover == null ? null : LivePreview(draft: d),
          styleSection: StyleControls(draft: d, pro: _unlocked),
        ),
        PublishStep(
          title: d.cleanTitle,
          imagePath: d.cover?.stillPath,
          shape: d.shape,
          fit: d.fit,
          rendering: _rendering,
          progress: _progress,
          stage: _stage,
          timeLeft: _rendering ? _timeLeft : null,
          videoReady: d.videoPath != null,
          onRender: _render,
          onCancel: _confirmCancel,
          onPublish: _publish,
          onPreview: _preview,
          onSave: _saveToPhone,
          onStartOver: _startOver,
          onSameLook: _sameLook,
          cards: [
            YoutubeTextCard(
              text: _ytText(),
              about: _about,
              onAboutChanged: () => setState(() {}),
              onCopy: _copy,
              credit: _credit,
              onCredit: _setCredit,
            ),
            if (_lastJob != null && !_lastJob!.isAlbum)
              ShortsCard(
                ready: d.shortsPath != null,
                onMake: _renderShorts,
                onWatch: () => _watch(d.shortsPath),
                onSave: () => _save(d.shortsPath),
                onShare: () => _share(d.shortsPath, short: true),
              ),
          ],
          remaining: _pro.isPro ? null : _remaining,
          extrasSummary: _extrasSummary(),
        ),
      ],
    );
  }

  Widget _slideshowTile() {
    final d = _draft;
    final locked = !_unlocked;
    return ExtraTile(
      icon: d.isVideo ? Icons.video_library_rounded : Icons.collections_rounded,
      title: d.isVideo ? 'More video clips' : 'Photo slideshow',
      subtitle: d.isVideo
          ? (d.images.length > 1
                ? '${d.images.length} clips play in order, like a music video'
                : 'Add clips that play one after another')
          : d.images.length > 1
          ? '${d.images.length} photos with smooth fades'
          : 'Add more photos that fade through the song',
      locked: locked,
      onTap: locked ? _openPaywall : _addPhoto,
      child: d.images.isEmpty
          ? null
          : PhotoStrip(photos: d.images, max: VideoDraft.maxPhotos, onAdd: _addPhoto, onRemove: d.removePhoto, videos: d.isVideo),
    );
  }

  Future<void> _openLyrics() async {
    final audio = _draft.audio;
    if (audio == null) return;
    final result = await LyricsScreen.open(
      context,
      audioPath: audio.path,
      text: _draft.lyricsText,
      synced: _draft.lyrics,
      embedded: _draft.embedded,
    );
    if (result == null) return;
    _draft.setLyrics(result.text, result.lines);
    if (result.syncing) _toast('AI is syncing your lyrics in the background. Carry on!');
  }

  /// Album mode: each song's name on screen while it plays (Pro).
  Widget _albumNamesTile() {
    final a = _draft.album;
    return _switchTile(
      icon: Icons.queue_music_rounded,
      title: 'Song names',
      subtitle: 'Each song\'s name shows while it plays, in your lyric style',
      value: a.showNames,
      onChanged: a.setShowNames,
    );
  }

  Widget _lyricsTile() {
    final d = _draft;
    final n = d.lyrics.length;
    final locked = !_unlocked;
    final mine = _sync.audioPath == d.audio?.path;
    final syncing = _sync.running && mine;
    final needsHelp = !_sync.running && mine && (_sync.struggled || _sync.error != null);

    final String subtitle;
    Widget trailing;
    if (syncing) {
      subtitle = _sync.status;
      trailing = SizedBox(
        width: 22,
        height: 22,
        child: CircularProgressIndicator(strokeWidth: 2.5, value: _sync.fraction, color: Brand.sunoOrange),
      );
    } else if (needsHelp) {
      subtitle = 'The AI needs your help with this song · tap to fix';
      trailing = const Icon(Icons.error_outline_rounded, color: Brand.youtubeRed);
    } else if (n > 0) {
      subtitle = '$n lines synced · tap to edit';
      trailing = const Icon(Icons.check_circle_rounded, color: Brand.sunoOrange);
    } else if (d.embedded?.timed != null) {
      subtitle = '✨ Lyrics + timing found in your song · tap to add';
      trailing = const Icon(Icons.chevron_right_rounded, color: Brand.sunoOrange);
    } else if (d.embedded != null) {
      subtitle = '✨ Lyrics found in your song · tap to sync';
      trailing = const Icon(Icons.chevron_right_rounded, color: Brand.sunoOrange);
    } else {
      subtitle = 'Paste lyrics and the AI times them to your song';
      trailing = const Icon(Icons.chevron_right_rounded, color: Brand.muted);
    }
    return ExtraTile(
      icon: Icons.lyrics_rounded,
      title: 'Lyric video',
      subtitle: subtitle,
      locked: locked,
      onTap: locked ? _openPaywall : _openLyrics,
      trailing: trailing,
    );
  }

  /// An on/off Pro extra (moving picture, title card).
  Widget _switchTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
    bool free = false,
  }) {
    final locked = !free && !_unlocked;
    return ExtraTile(
      icon: icon,
      title: title,
      subtitle: subtitle,
      locked: locked,
      pro: !free,
      onTap: locked ? _openPaywall : () => onChanged(!value),
      trailing: Switch(value: value, onChanged: onChanged),
    );
  }

  Widget _zoomTile() => _switchTile(
    icon: Icons.zoom_out_map_rounded,
    title: 'Moving picture',
    subtitle: 'Your picture slowly zooms in and out, like a film',
    value: _draft.zoom,
    onChanged: _draft.setZoom,
  );

  /// Moves with the beat (Pro): on/off, then which effect.
  Widget _beatTile() {
    final beat = _draft.beat;
    final locked = !_unlocked;
    return ExtraTile(
      icon: Icons.graphic_eq_rounded,
      title: 'Moves with the beat',
      subtitle: 'Your picture pulses and flashes on every hit, and goes big on the drop',
      locked: locked,
      onTap: locked ? _openPaywall : () => _draft.setBeat(beat == null ? BeatStyle.both : null),
      trailing: Switch(value: beat != null, onChanged: (on) => _draft.setBeat(on ? BeatStyle.both : null)),
      child: beat == null
          ? null
          : ChoiceRow<BeatStyle>(
              label: 'Beat effect',
              note: 'Shows in the finished video',
              values: BeatStyle.values,
              selected: beat,
              chipOf: (b) => Text(b.label),
              onSelect: _draft.setBeat,
            ),
    );
  }

  Widget _titleCardTile() => _switchTile(
    icon: Icons.title_rounded,
    title: 'Title card',
    subtitle: 'Song name and artist fade in at the start. Free!',
    free: true,
    value: _draft.titleCard,
    onChanged: _draft.setTitleCard,
  );

  /// e.g. "Sound wave · 12 lyric lines" for the publish summary.
  String? _extrasSummary() {
    final d = _draft;
    if (!_unlocked) {
      // Free users still get the free extras listed.
      final free = [
        if (d.isAlbum) 'Album: ${d.album.tracks.length} songs',
        if (d.waveform) 'Sound wave',
        if (d.titleCard) 'Title card',
      ];
      return free.isEmpty ? null : free.join(' · ');
    }
    final parts = [
      if (d.isAlbum) 'Album: ${d.album.tracks.length} songs',
      if (d.isAlbum && d.album.showNames) 'Song names',
      if (d.waveform) 'Sound wave',
      if (d.isVideo) d.images.length > 1 ? '${d.images.length} video clips' : 'Video background',
      if (!d.isVideo && d.images.length > 1) '${d.images.length} photos',
      if (d.lyrics.isNotEmpty) '${d.lyrics.length} lyric lines',
      if (d.zoom) 'Moving picture',
      if (d.beat != null) 'Moves with the beat',
      if (d.titleCard) 'Title card',
      if (d.waveform || d.lyrics.isNotEmpty) StylePreset.nameFor(d.style) ?? 'Custom style',
      // Only once a song and cover are picked: toJob needs both.
      if (!_pro.isPro && d.audio != null && d.images.isNotEmpty && d.toJob(isPro: true).usesPro)
        '🎁 uses 1 free Pro video',
    ];
    return parts.isEmpty ? null : parts.join(' · ');
  }
}
