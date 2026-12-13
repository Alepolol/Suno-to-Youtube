import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../services/frame_options.dart';
import '../services/picker_service.dart';
import '../services/share_service.dart';
import '../services/video_maker.dart';
import '../utils/file_names.dart';
import '../widgets/cover_preview.dart';
import '../widgets/layout_picker.dart';
import '../widgets/render_panel.dart';
import '../widgets/step_card.dart';

/// The only screen: pick song, pick cover, make video, share.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _maker = VideoMaker();
  final _title = TextEditingController();

  PickedFile? _audio;
  PickedFile? _image;
  VideoShape _shape = VideoShape.original;
  FitStyle _fit = FitStyle.blur;
  bool _rendering = false;
  double _progress = 0;
  String? _videoPath;

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  Future<void> _pickAudio() async {
    final file = await PickerService.pickAudio();
    if (file == null) return;
    setState(() {
      _audio = file;
      _videoPath = null;
      _title.text = titleFromFileName(file.name);
    });
  }

  Future<void> _pickImage() async {
    final file = await PickerService.pickImage();
    if (file == null) return;
    setState(() {
      _image = file;
      _videoPath = null;
    });
  }

  Future<void> _render() async {
    final audio = _audio, image = _image;
    if (audio == null || image == null) return;
    setState(() {
      _rendering = true;
      _progress = 0;
      _videoPath = null;
    });
    try {
      final path = await _maker.make(
        audioPath: audio.path,
        imagePath: image.path,
        title: _title.text.trim().isEmpty ? titleFromFileName(audio.name) : _title.text.trim(),
        shape: _shape,
        fit: _fit,
        onProgress: (p) {
          if (mounted) setState(() => _progress = p);
        },
      );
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

  Future<void> _share() async {
    final path = _videoPath;
    if (path == null) return;
    await ShareService.shareVideo(path, _title.text.trim());
  }

  Future<void> _copyTitle() async {
    await Clipboard.setData(ClipboardData(text: _title.text.trim()));
    _toast('Title copied. Paste it in YouTube.');
  }

  void _toast(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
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

  @override
  Widget build(BuildContext context) {
    final audio = _audio, image = _image;
    return Scaffold(
      appBar: AppBar(title: const Text('Suno to YouTube')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          StepCard(
            number: 1,
            title: 'Your song',
            subtitle: audio?.name ?? 'Pick the MP3 you downloaded from Suno',
            done: audio != null,
            action: TextButton(
              onPressed: _rendering ? null : _pickAudio,
              child: Text(audio == null ? 'Pick' : 'Change'),
            ),
            child: audio == null
                ? null
                : TextField(
                    controller: _title,
                    enabled: !_rendering,
                    decoration: InputDecoration(
                      labelText: 'Title',
                      border: const OutlineInputBorder(),
                      suffixIcon: IconButton(
                        tooltip: 'Copy title',
                        icon: const Icon(Icons.copy),
                        onPressed: _copyTitle,
                      ),
                    ),
                  ),
          ),
          StepCard(
            number: 2,
            title: 'Your cover',
            subtitle: image?.name ?? 'Pick any picture',
            done: image != null,
            action: TextButton(
              onPressed: _rendering ? null : _pickImage,
              child: Text(image == null ? 'Pick' : 'Change'),
            ),
            child: image == null
                ? null
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      CoverPreview(imagePath: image.path, shape: _shape, fit: _fit),
                      const SizedBox(height: 12),
                      LayoutPicker(
                        shape: _shape,
                        fit: _fit,
                        enabled: !_rendering,
                        onShape: (v) => setState(() {
                          _shape = v;
                          _videoPath = null;
                        }),
                        onFit: (v) => setState(() {
                          _fit = v;
                          _videoPath = null;
                        }),
                      ),
                    ],
                  ),
          ),
          StepCard(
            number: 3,
            title: 'Make & share',
            subtitle: _videoPath != null ? 'Video ready' : 'Takes a few seconds to a minute',
            done: _videoPath != null,
            child: RenderPanel(
              canRender: audio != null && image != null,
              rendering: _rendering,
              progress: _progress,
              videoReady: _videoPath != null,
              onRender: _render,
              onCancel: _maker.cancel,
              onShare: _share,
            ),
          ),
        ],
      ),
    );
  }
}
