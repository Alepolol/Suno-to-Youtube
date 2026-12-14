import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../services/frame_options.dart';
import '../services/picker_service.dart';
import '../services/share_service.dart';
import '../services/usage_limit.dart';
import '../services/video_maker.dart';
import '../theme/brand.dart';
import '../utils/file_names.dart';
import '../widgets/gradient_button.dart';
import '../widgets/step_header.dart';
import 'steps/cover_step.dart';
import 'steps/publish_step.dart';
import 'steps/song_step.dart';

/// The whole app: three screens (song, cover, publish), one at a time.
/// This file holds the choices you've made and moves between the steps.
class WizardScreen extends StatefulWidget {
  const WizardScreen({super.key});

  @override
  State<WizardScreen> createState() => _WizardScreenState();
}

class _WizardScreenState extends State<WizardScreen> {
  static const _steps = 3;

  final _pages = PageController();
  final _maker = VideoMaker();
  final _title = TextEditingController();

  int _step = 0;
  PickedFile? _audio;
  PickedFile? _image;
  VideoShape _shape = VideoShape.original;
  FitStyle _fit = FitStyle.blur;
  bool _rendering = false;
  double _progress = 0;
  String? _videoPath;

  /// Free videos left today. Null until loaded from the phone.
  int? _remaining;

  @override
  void initState() {
    super.initState();
    _refreshRemaining();
  }

  Future<void> _refreshRemaining() async {
    final left = await UsageLimit.remainingToday();
    if (mounted) setState(() => _remaining = left);
  }

  @override
  void dispose() {
    _pages.dispose();
    _title.dispose();
    super.dispose();
  }

  // ---------- moving between steps ----------

  /// Can the user press Next on the current step?
  bool get _canGoNext => switch (_step) {
        0 => _audio != null,
        1 => _image != null,
        _ => false,
      };

  void _goTo(int step) {
    FocusScope.of(context).unfocus(); // hide the keyboard
    setState(() => _step = step);
    _pages.animateToPage(
      step,
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeOutCubic,
    );
  }

  /// Android back button: go back a step instead of closing the app.
  bool _handleBack() {
    if (_rendering) return false;
    if (_step > 0) {
      _goTo(_step - 1);
      return false;
    }
    return true;
  }

  // ---------- actions ----------

  /// Any change to song, cover or layout means the old video is out of date.
  void _changed(VoidCallback update) => setState(() {
        update();
        _videoPath = null;
      });

  Future<void> _pickAudio() async {
    final file = await PickerService.pickAudio();
    if (file == null) return;
    _changed(() {
      _audio = file;
      _title.text = titleFromFileName(file.name);
    });
  }

  Future<void> _pickImage() async {
    final file = await PickerService.pickImage();
    if (file == null) return;
    _changed(() => _image = file);
  }

  String get _cleanTitle {
    final t = _title.text.trim();
    final audio = _audio;
    if (t.isNotEmpty) return t;
    return audio == null ? '' : titleFromFileName(audio.name);
  }

  Future<void> _render() async {
    final audio = _audio, image = _image;
    if (audio == null || image == null) return;
    if (await UsageLimit.remainingToday() <= 0) {
      _showLimitReached();
      return;
    }
    setState(() {
      _rendering = true;
      _progress = 0;
      _videoPath = null;
    });
    try {
      final path = await _maker.make(
        audioPath: audio.path,
        imagePath: image.path,
        title: _cleanTitle,
        shape: _shape,
        fit: _fit,
        onProgress: (p) {
          if (mounted) setState(() => _progress = p);
        },
      );
      await UsageLimit.recordVideo();
      await _refreshRemaining();
      if (mounted) setState(() => _videoPath = path);
    } on VideoCancelled {
      _toast('Cancelled.');
    } on VideoFailed catch (e) {
      _showError(e.details);
    } catch (e) {
      _showError('$e');
    } finally {
      if (mounted) setState(() => _rendering = false);
    }
  }

  /// Clears everything and goes back to step 1 for a brand-new video.
  void _startOver() {
    setState(() {
      _audio = null;
      _image = null;
      _videoPath = null;
      _progress = 0;
      _title.clear();
    });
    _goTo(0);
  }

  void _showLimitReached() {
    if (!mounted) return;
    showDialog<void>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Daily limit reached'),
        content: const Text(
          'You\'ve made ${UsageLimit.freePerDay} free videos today. '
          'Your limit resets at midnight.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('OK')),
        ],
      ),
    );
  }

  Future<void> _publish() async {
    final path = _videoPath;
    if (path == null) return;
    await ShareService.shareVideo(path, _cleanTitle);
  }

  Future<void> _copyTitle() async {
    await Clipboard.setData(ClipboardData(text: _cleanTitle));
    _toast('Title copied. Paste it in YouTube.');
  }

  void _toast(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), behavior: SnackBarBehavior.floating),
    );
  }

  void _showError(String details) {
    if (!mounted) return;
    showDialog<void>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Something went wrong'),
        content: SingleChildScrollView(
          child: SelectableText(details, style: const TextStyle(fontSize: 11)),
        ),
        actions: [
          TextButton(
            onPressed: () => Clipboard.setData(ClipboardData(text: details)),
            child: const Text('Copy error'),
          ),
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('OK')),
        ],
      ),
    );
  }

  // ---------- screen ----------

  static const _headers = [
    ('Your song', 'Pick the track you made on Suno.'),
    ('Your cover', 'Pick a picture and how it sits in the frame.'),
    ('Publish', 'Make the video, then slide it to YouTube.'),
  ];

  @override
  Widget build(BuildContext context) {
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
                  StepHeader(
                    step: _step,
                    total: _steps,
                    title: header.$1,
                    subtitle: header.$2,
                  ),
                  const SizedBox(height: 24),
                  Expanded(
                    child: PageView(
                      controller: _pages,
                      // Only the buttons move between steps, so you can't
                      // swipe past a step you haven't finished.
                      physics: const NeverScrollableScrollPhysics(),
                      children: [
                        SongStep(
                          audio: _audio,
                          titleController: _title,
                          onPick: _pickAudio,
                          onCopyTitle: _copyTitle,
                        ),
                        CoverStep(
                          image: _image,
                          shape: _shape,
                          fit: _fit,
                          onPick: _pickImage,
                          onShape: (v) => _changed(() => _shape = v),
                          onFit: (v) => _changed(() => _fit = v),
                        ),
                        PublishStep(
                          title: _cleanTitle,
                          imagePath: _image?.path,
                          shape: _shape,
                          fit: _fit,
                          rendering: _rendering,
                          progress: _progress,
                          videoReady: _videoPath != null,
                          onRender: _render,
                          onCancel: _maker.cancel,
                          onPublish: _publish,
                          onStartOver: _startOver,
                          remaining: _remaining,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  _BottomBar(
                    step: _step,
                    lastStep: _steps - 1,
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
  }
}

/// Back / Next buttons. Next is hidden on the last step,
/// where the Make video button and slider take over.
class _BottomBar extends StatelessWidget {
  const _BottomBar({
    required this.step,
    required this.lastStep,
    required this.canGoNext,
    required this.locked,
    required this.onBack,
    required this.onNext,
  });

  final int step;
  final int lastStep;
  final bool canGoNext;
  final bool locked;
  final VoidCallback onBack;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    final showBack = step > 0;
    final showNext = step < lastStep;
    if (!showBack && !showNext) return const SizedBox.shrink();
    return Row(
      children: [
        if (showBack)
          TextButton.icon(
            onPressed: locked ? null : onBack,
            icon: const Icon(Icons.arrow_back_rounded),
            label: const Text('Back'),
            style: TextButton.styleFrom(foregroundColor: Brand.muted),
          ),
        if (showNext) ...[
          if (showBack) const SizedBox(width: 12),
          Expanded(
            child: GradientButton(
              label: 'Next',
              icon: Icons.arrow_forward_rounded,
              onPressed: canGoNext && !locked ? onNext : null,
            ),
          ),
        ],
      ],
    );
  }
}
