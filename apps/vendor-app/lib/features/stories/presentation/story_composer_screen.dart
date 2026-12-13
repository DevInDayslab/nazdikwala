import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/media/picked_image.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/media_upload_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import '../data/vendor_stories_repository.dart';
import 'story_chrome.dart';

/// Text on a colour, or a photo with a caption. Pops true once posted.
class StoryComposerScreen extends ConsumerStatefulWidget {
  const StoryComposerScreen({super.key});

  @override
  ConsumerState<StoryComposerScreen> createState() =>
      _StoryComposerScreenState();
}

class _StoryComposerScreenState extends ConsumerState<StoryComposerScreen> {
  final _text = TextEditingController();
  final _caption = TextEditingController();
  var _isPhoto = false;
  var _color = storyColors.first;
  String? _photoPath;
  var _posting = false;

  @override
  void dispose() {
    _text.dispose();
    _caption.dispose();
    super.dispose();
  }

  bool get _ready =>
      _isPhoto ? _photoPath != null : _text.text.trim().isNotEmpty;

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

  Future<void> _post() async {
    FocusScope.of(context).unfocus();
    setState(() => _posting = true);
    try {
      final stories = ref.read(vendorStoriesRepositoryProvider);
      if (_isPhoto) {
        final url = await ref
            .read(mediaUploadServiceProvider)
            .uploadImageFile(filePath: _photoPath!, purpose: 'vendor_banner');
        await stories.postImage(url, _caption.text.trim());
      } else {
        await stories.postText(_text.text.trim(), _color);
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
                    SegmentedButton<bool>(
                      style: SegmentedButton.styleFrom(
                        selectedBackgroundColor: storyColors.first,
                        selectedForegroundColor: Colors.white,
                      ),
                      segments: const [
                        ButtonSegment(
                          value: false,
                          label: Text('Text'),
                          icon: Icon(LucideIcons.type),
                        ),
                        ButtonSegment(
                          value: true,
                          label: Text('Photo'),
                          icon: Icon(LucideIcons.image),
                        ),
                      ],
                      selected: {_isPhoto},
                      onSelectionChanged: (value) =>
                          setState(() => _isPhoto = value.first),
                    ),
                    VGapPx(12),
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(r.rw(16)),
                        child: _isPhoto
                            ? _photo(context)
                            : _textCanvas(context),
                      ),
                    ),
                    VGapPx(12),
                    if (_isPhoto)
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

  Widget _textCanvas(BuildContext context) {
    final r = context.r;
    final style = TextStyle(
      color: Colors.white,
      fontSize: r.sp(26),
      fontWeight: FontWeight.w700,
    );
    return ColoredBox(
      color: _color,
      child: Center(
        child: SingleChildScrollView(
          padding: EdgeInsets.all(r.rw(24)),
          child: TextField(
            controller: _text,
            onChanged: (_) => setState(() {}),
            textAlign: TextAlign.center,
            textCapitalization: TextCapitalization.sentences,
            maxLength: 280,
            maxLines: null,
            cursorColor: Colors.white,
            style: style,
            decoration: InputDecoration(
              filled: false,
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              counterText: '',
              hintText: 'Type something',
              hintStyle: style.copyWith(color: Colors.white70),
            ),
          ),
        ),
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
