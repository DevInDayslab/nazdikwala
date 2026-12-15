import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/media/picked_image.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/media_upload_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import '../../stories/presentation/story_chrome.dart';
import '../data/vendor_posts_repository.dart';

const _maxPhotos = 10;

/// One or more photos and a caption. Pops true once posted.
class PostComposerScreen extends ConsumerStatefulWidget {
  const PostComposerScreen({super.key});

  @override
  ConsumerState<PostComposerScreen> createState() => _PostComposerScreenState();
}

class _PostComposerScreenState extends ConsumerState<PostComposerScreen> {
  final _caption = TextEditingController();
  final _photos = <String>[];
  var _posting = false;

  @override
  void dispose() {
    _caption.dispose();
    super.dispose();
  }

  void _show(String message) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));

  Future<void> _pick() async {
    try {
      final files = await ImagePicker().pickMultiImage(
        maxWidth: 1600,
        maxHeight: 1600,
        imageQuality: 90,
        limit: _maxPhotos - _photos.length,
      );
      for (final file in files.take(_maxPhotos - _photos.length)) {
        final path = await importPickedImage(
          file.path,
          maxSide: 1600,
          quality: 74,
        );
        _photos.add(path);
      }
      if (mounted) setState(() {});
    } catch (_) {
      if (mounted) _show('Could not use those photos.');
    }
  }

  Future<void> _post() async {
    FocusScope.of(context).unfocus();
    setState(() => _posting = true);
    try {
      final uploads = ref.read(mediaUploadServiceProvider);
      final urls = <String>[];
      for (final path in _photos) {
        urls.add(
          await uploads.uploadImageFile(
            filePath: path,
            purpose: 'product_image',
          ),
        );
      }
      await ref
          .read(vendorPostsRepositoryProvider)
          .create(_caption.text.trim(), urls);
      if (mounted) Navigator.of(context).pop(true);
    } on ApiException catch (error) {
      if (mounted) _show(error.message);
    } catch (_) {
      if (mounted) _show('Could not post. Try again.');
    } finally {
      if (mounted) setState(() => _posting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final size = r.rw(96);

    return Scaffold(
      backgroundColor: AppColors.background,
      resizeToAvoidBottomInset: true,
      body: SafeArea(
        child: Column(
          children: [
            const StoryPageHeader('New post'),
            Expanded(
              child: ListView(
                padding: r.screenInsets(top: r.rh(8), bottom: r.rh(12)),
                children: [
                  SizedBox(
                    height: size,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      children: [
                        for (var i = 0; i < _photos.length; i++)
                          Padding(
                            padding: EdgeInsets.only(right: r.rw(10)),
                            child: Stack(
                              children: [
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(r.rw(12)),
                                  child: Image.file(
                                    File(_photos[i]),
                                    width: size,
                                    height: size,
                                    fit: BoxFit.cover,
                                  ),
                                ),
                                Positioned(
                                  top: 4,
                                  right: 4,
                                  child: GestureDetector(
                                    onTap: () =>
                                        setState(() => _photos.removeAt(i)),
                                    child: const CircleAvatar(
                                      radius: 11,
                                      backgroundColor: Colors.black54,
                                      child: Icon(
                                        LucideIcons.x,
                                        size: 14,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        if (_photos.length < _maxPhotos)
                          GestureDetector(
                            onTap: _pick,
                            child: Container(
                              width: size,
                              height: size,
                              decoration: BoxDecoration(
                                color: AppColors.surface,
                                borderRadius: BorderRadius.circular(r.rw(12)),
                                border: Border.all(color: AppColors.border),
                              ),
                              child: const Icon(
                                LucideIcons.imagePlus,
                                color: AppColors.brandOrange,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  VGapPx(6),
                  Text(
                    '${_photos.length}/$_maxPhotos photos. Several photos show as a swipeable carousel.',
                    style: GoogleFonts.inter(
                      fontSize: r.sp(12),
                      color: AppColors.textSecondary,
                    ),
                  ),
                  VGapPx(16),
                  TextField(
                    controller: _caption,
                    maxLength: 1000,
                    minLines: 4,
                    maxLines: 8,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: InputDecoration(
                      hintText: 'Write a caption…',
                      filled: true,
                      fillColor: AppColors.surface,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(r.rw(14)),
                        borderSide: const BorderSide(color: AppColors.border),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: r.screenInsets(top: r.rh(8), bottom: r.rh(12)),
              child: FilledButton(
                style: storyPrimaryButtonStyle(context),
                onPressed: _photos.isEmpty || _posting ? null : _post,
                child: _posting
                    ? const SizedBox.square(
                        dimension: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Text('Post'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
