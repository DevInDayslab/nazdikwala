import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:video_compress/video_compress.dart';
import 'package:video_player/video_player.dart';

import '../../../core/media/picked_image.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/media_upload_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import '../data/story_overlay.dart';
import '../data/vendor_stories_repository.dart';
import 'story_overlay_editor.dart';
import 'story_trim_sheet.dart';
import 'story_chrome.dart';

enum _StoryMode { text, photo, video }

/// Text on a colour, a photo, or a short video, with an optional caption. Pops true once posted.
class StoryComposerScreen extends ConsumerStatefulWidget {
  const StoryComposerScreen({super.key});

  @override
  ConsumerState<StoryComposerScreen> createState() =>
      _StoryComposerScreenState();
}

class _StoryComposerScreenState extends ConsumerState<StoryComposerScreen> {
  final _editor = GlobalKey<StoryOverlayEditorState>();
  var _overlays = <StoryOverlay>[];
  final _caption = TextEditingController();
  var _mode = _StoryMode.text;
  String? _videoPath;
  VideoPlayerController? _video;
  var _preparingVideo = false;
  bool get _isPhoto => _mode == _StoryMode.photo;
  bool get _isVideo => _mode == _StoryMode.video;
  var _color = storyColors.first;
  String? _photoPath;
  var _posting = false;

  @override
  void dispose() {
    _caption.dispose();
    _video?.dispose();
    super.dispose();
  }

  bool get _ready => _isPhoto
      ? _photoPath != null
      : _isVideo
      ? _videoPath != null && !_preparingVideo
      : _overlays.isNotEmpty;

  void _show(String message) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));

  Future<void> _pick(ImageSource source) async {
    try {
      // Shrunk natively first: a story only needs to fill a phone screen.
      final file = await ImagePicker().pickImage(
        source: source,
        maxWidth: 1080,
        maxHeight: 1920,
        imageQuality: 90,
      );
      if (file == null) return;
      final path = await importPickedImage(
        file.path,
        maxSide: 1600,
        quality: 72,
      );
      if (mounted) setState(() => _photoPath = path);
    } catch (_) {
      if (mounted) _show('Could not use that photo.');
    }
  }

  /// A story clip: up to a minute, trimmed by the vendor and squeezed to a
  /// phone-friendly size.
  Future<void> _pickVideo(ImageSource source) async {
    try {
      final picked = await ImagePicker().pickVideo(
        source: source,
        maxDuration: const Duration(seconds: storyMaxVideoSeconds),
      );
      if (picked == null || !mounted) return;
      final trim = await showStoryTrimSheet(context, picked.path);
      if (trim == null || !mounted) return;
      setState(() => _preparingVideo = true);
      String? path;
      for (final quality in [
        VideoQuality.MediumQuality,
        VideoQuality.LowQuality,
      ]) {
        final info = await VideoCompress.compressVideo(
          picked.path,
          quality: quality,
          deleteOrigin: false,
          includeAudio: true,
          startTime: trim.startSeconds,
          duration: trim.durationSeconds,
        );
        path = info?.path;
        if (path == null) throw StateError('compress failed');
        if (await File(path).length() <= 28 * 1024 * 1024) break;
        if (quality == VideoQuality.LowQuality) {
          if (mounted) _show('That video is too large. Pick a shorter part.');
          return;
        }
      }
      final controller = VideoPlayerController.file(File(path!));
      await controller.initialize();
      await controller.setLooping(true);
      await controller.play();
      await _video?.dispose();
      if (!mounted) {
        await controller.dispose();
        return;
      }
      setState(() {
        _videoPath = path;
        _video = controller;
      });
    } catch (_) {
      if (mounted) _show('Could not use that video.');
    } finally {
      if (mounted) setState(() => _preparingVideo = false);
    }
  }

  Future<void> _post() async {
    FocusScope.of(context).unfocus();
    setState(() => _posting = true);
    try {
      final stories = ref.read(vendorStoriesRepositoryProvider);
      if (_isPhoto) {
        final url = await ref
            .read(mediaUploadServiceProvider)
            .uploadImageFile(filePath: _photoPath!, purpose: 'vendor_banner');
        await stories.postImage(url, _caption.text.trim(), _overlays);
      } else if (_isVideo) {
        final url = await ref
            .read(mediaUploadServiceProvider)
            .uploadVideoFile(_videoPath!);
        await stories.postVideo(
          url,
          _caption.text.trim(),
          _overlays,
          durationMs: _video?.value.duration.inMilliseconds,
        );
      } else {
        await stories.postText(
          _overlays.map((o) => o.text).join(' ').trim(),
          _color,
          _overlays,
        );
      }
      if (mounted) Navigator.of(context).pop(true);
    } on ApiException catch (error) {
      if (mounted) _show(error.message);
    } catch (_) {
      if (mounted) _show('Could not post your story. Try again.');
    } finally {
      if (mounted) setState(() => _posting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            const StoryPageHeader('New story'),
            Expanded(
              child: Padding(
                padding: r.screenInsets(top: r.rh(12), bottom: r.rh(12)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SegmentedButton<_StoryMode>(
                      style: SegmentedButton.styleFrom(
                        selectedBackgroundColor: storyColors.first,
                        selectedForegroundColor: Colors.white,
                      ),
                      segments: const [
                        ButtonSegment(
                          value: _StoryMode.text,
                          label: Text('Text'),
                          icon: Icon(LucideIcons.type),
                        ),
                        ButtonSegment(
                          value: _StoryMode.photo,
                          label: Text('Photo'),
                          icon: Icon(LucideIcons.image),
                        ),
                        ButtonSegment(
                          value: _StoryMode.video,
                          label: Text('Video'),
                          icon: Icon(LucideIcons.video),
                        ),
                      ],
                      selected: {_mode},
                      onSelectionChanged: (value) =>
                          setState(() => _mode = value.first),
                    ),
                    VGapPx(12),
                    Expanded(
                      child: Center(
                        child: StoryOverlayEditor(
                          key: _editor,
                          overlays: _overlays,
                          onChanged: (value) =>
                              setState(() => _overlays = value),
                          hint: _isPhoto || _isVideo
                              ? null
                              : 'Tap "Add text" to start',
                          child: _isPhoto
                              ? _photo(context)
                              : _isVideo
                              ? _videoCanvas(context)
                              : ColoredBox(color: _color),
                        ),
                      ),
                    ),
                    VGapPx(8),
                    TextButton.icon(
                      onPressed: () => _editor.currentState?.addText(),
                      icon: const Icon(LucideIcons.type),
                      label: const Text('Add text'),
                    ),
                    VGapPx(12),
                    if (_isPhoto || _isVideo)
                      TextField(
                        controller: _caption,
                        maxLength: 280,
                        minLines: 1,
                        maxLines: 2,
                        decoration: const InputDecoration(
                          hintText: 'Add a caption (optional)',
                          counterText: '',
                        ),
                      )
                    else
                      _swatches(context),
                    VGapPx(12),
                    FilledButton(
                      style: storyPrimaryButtonStyle(context),
                      onPressed: _ready && !_posting ? _post : null,
                      child: _posting
                          ? SizedBox.square(
                              dimension: r.rw(20),
                              child: const CircularProgressIndicator(
                                strokeWidth: 2,
                              ),
                            )
                          : const Text('Share to story'),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _videoCanvas(BuildContext context) {
    final controller = _video;
    final pickers = Wrap(
      alignment: WrapAlignment.center,
      spacing: context.r.rw(10),
      children: [
        FilledButton.icon(
          style: FilledButton.styleFrom(
            backgroundColor: Colors.white,
            foregroundColor: storyColors.first,
          ),
          onPressed: _preparingVideo
              ? null
              : () => _pickVideo(ImageSource.gallery),
          icon: const Icon(LucideIcons.video),
          label: Text(controller == null ? 'Gallery' : 'Change'),
        ),
        FilledButton.icon(
          style: FilledButton.styleFrom(
            backgroundColor: Colors.white,
            foregroundColor: storyColors.first,
          ),
          onPressed: _preparingVideo
              ? null
              : () => _pickVideo(ImageSource.camera),
          icon: const Icon(LucideIcons.camera),
          label: const Text('Record'),
        ),
      ],
    );
    return ColoredBox(
      color: AppColors.vendorDark,
      child: _preparingVideo
          ? const Center(child: CircularProgressIndicator(color: Colors.white))
          : controller == null
          ? Center(child: pickers)
          : Stack(
              fit: StackFit.expand,
              children: [
                Center(
                  child: AspectRatio(
                    aspectRatio: controller.value.aspectRatio,
                    child: VideoPlayer(controller),
                  ),
                ),
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: context.r.rw(8),
                  child: pickers,
                ),
              ],
            ),
    );
  }

  Widget _photo(BuildContext context) {
    final path = _photoPath;
    final pickers = Wrap(
      alignment: WrapAlignment.center,
      spacing: context.r.rw(10),
      children: [
        FilledButton.icon(
          style: FilledButton.styleFrom(
            backgroundColor: Colors.white,
            foregroundColor: storyColors.first,
          ),
          onPressed: () => _pick(ImageSource.gallery),
          icon: const Icon(LucideIcons.image),
          label: Text(path == null ? 'Gallery' : 'Change'),
        ),
        FilledButton.icon(
          style: FilledButton.styleFrom(
            backgroundColor: Colors.white,
            foregroundColor: storyColors.first,
          ),
          onPressed: () => _pick(ImageSource.camera),
          icon: const Icon(LucideIcons.camera),
          label: const Text('Camera'),
        ),
      ],
    );
    return ColoredBox(
      color: AppColors.vendorDark,
      child: path == null
          ? Center(child: pickers)
          : Stack(
              fit: StackFit.expand,
              children: [
                Image.file(File(path), fit: BoxFit.contain),
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: context.r.rw(8),
                  child: pickers,
                ),
              ],
            ),
    );
  }

  Widget _swatches(BuildContext context) {
    final r = context.r;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        for (final (index, color) in storyColors.indexed)
          Semantics(
            button: true,
            selected: color == _color,
            label: 'Background colour ${index + 1}',
            child: GestureDetector(
              onTap: () => setState(() => _color = color),
              child: Container(
                width: r.rw(40),
                height: r.rw(40),
                decoration: BoxDecoration(
                  color: color,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: color == _color
                        ? AppColors.brandOrange
                        : AppColors.border,
                    width: color == _color ? 3 : 1,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
