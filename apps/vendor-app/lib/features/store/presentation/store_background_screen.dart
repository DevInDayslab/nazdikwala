import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:video_compress/video_compress.dart';

import '../../../core/media/picked_image.dart';
import '../../../core/network/media_upload_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../stories/presentation/story_trim_sheet.dart';
import '../../vendor/application/vendor_profile_provider.dart';
import '../../vendor/domain/vendor_profile.dart';

const _maxItems = 6;
const _maxVideoSeconds = 15;

/// One tile in the editor: already on the server (url) or just picked (path).
class _Slot {
  _Slot.remote(CoverMediaItem item)
    : url = item.url,
      path = null,
      isVideo = item.isVideo;
  _Slot.local(this.path, {required this.isVideo}) : url = null;

  final String? url;
  final String? path;
  final bool isVideo;
}

/// The vendor's shop background: up to six photos or short videos that
/// customers swipe through at the top of the shop page.
class StoreBackgroundScreen extends ConsumerStatefulWidget {
  const StoreBackgroundScreen({super.key});

  @override
  ConsumerState<StoreBackgroundScreen> createState() => _State();
}

class _State extends ConsumerState<StoreBackgroundScreen> {
  late final List<_Slot> _slots;
  bool _busy = false;
  bool _dirty = false;

  @override
  void initState() {
    super.initState();
    final profile = ref.read(myVendorProvider).asData?.value;
    final media = profile?.coverMedia ?? const <CoverMediaItem>[];
    _slots = [
      if (media.isNotEmpty)
        for (final item in media) _Slot.remote(item)
      else if ((profile?.coverImageUrl ?? '').isNotEmpty)
        _Slot.remote(CoverMediaItem(url: profile!.coverImageUrl!)),
    ];
  }

  void _show(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  Future<void> _addPhotos() async {
    final room = _maxItems - _slots.length;
    final picked = await ImagePicker().pickMultiImage(limit: room);
    if (picked.isEmpty || !mounted) return;
    setState(() => _busy = true);
    try {
      for (final file in picked.take(room)) {
        final path = await importPickedPhoto(file.path, maxSide: 1600);
        _slots.add(_Slot.local(path, isVideo: false));
      }
      _dirty = true;
    } catch (_) {
      _show('Could not read that photo.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _addVideo() async {
    final picked = await ImagePicker().pickVideo(
      source: ImageSource.gallery,
      maxDuration: const Duration(minutes: 5),
    );
    if (picked == null || !mounted) return;
    final trim = await showStoryTrimSheet(context, picked.path);
    if (trim == null || !mounted) return;
    setState(() => _busy = true);
    try {
      final info = await VideoCompress.compressVideo(
        picked.path,
        quality: VideoQuality.LowQuality,
        deleteOrigin: false,
        includeAudio: false,
        startTime: trim.startSeconds,
        duration: trim.durationSeconds.clamp(1, _maxVideoSeconds),
      );
      final path = info?.path;
      if (path == null) throw StateError('compress failed');
      if (await File(path).length() > 8 * 1024 * 1024) {
        _show('That video is too large. Pick a shorter part.');
        return;
      }
      _slots.add(_Slot.local(path, isVideo: true));
      _dirty = true;
    } catch (_) {
      _show('Could not prepare that video.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _add() async {
    if (_slots.length >= _maxItems) {
      _show('You can add up to $_maxItems.');
      return;
    }
    final choice = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: AppColors.surface,
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(LucideIcons.image),
              title: const Text('Photos'),
              onTap: () => Navigator.pop(context, 'photo'),
            ),
            ListTile(
              leading: const Icon(LucideIcons.video),
              title: Text('Video (up to $_maxVideoSeconds seconds)'),
              onTap: () => Navigator.pop(context, 'video'),
            ),
          ],
        ),
      ),
    );
    if (choice == 'photo') await _addPhotos();
    if (choice == 'video') await _addVideo();
  }

  Future<void> _save() async {
    setState(() => _busy = true);
    try {
      final uploader = ref.read(mediaUploadServiceProvider);
      final media = <Map<String, String>>[];
      for (final slot in _slots) {
        final url =
            slot.url ??
            (slot.isVideo
                ? await uploader.uploadVideoFile(slot.path!)
                : await uploader.uploadImageFile(
                    filePath: slot.path!,
                    purpose: 'vendor_banner',
                  ));
        media.add({'type': slot.isVideo ? 'VIDEO' : 'IMAGE', 'url': url});
      }
      await ref.read(vendorProfileProvider.notifier).updateProfile({
        'coverMedia': media,
      });
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (_) {
      if (mounted) {
        setState(() => _busy = false);
        _show('Could not save. Check your connection and try again.');
      }
    }
  }

  void _menu(int index) async {
    final action = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: AppColors.surface,
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (index != 0)
              ListTile(
                leading: const Icon(LucideIcons.arrowUpToLine),
                title: const Text('Make first'),
                onTap: () => Navigator.pop(context, 'first'),
              ),
            ListTile(
              leading: const Icon(LucideIcons.trash2, color: AppColors.error),
              title: const Text(
                'Remove',
                style: TextStyle(color: AppColors.error),
              ),
              onTap: () => Navigator.pop(context, 'remove'),
            ),
          ],
        ),
      ),
    );
    if (action == null) return;
    setState(() {
      final slot = _slots.removeAt(index);
      if (action == 'first') _slots.insert(0, slot);
      _dirty = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final canAdd = _slots.length < _maxItems;
    return PopScope(
      canPop: !_busy,
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          title: const Text('Shop background'),
          backgroundColor: AppColors.background,
          surfaceTintColor: Colors.transparent,
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
          children: [
            const Text(
              'Customers swipe through these at the top of your shop page. '
              'The first one is your main cover.',
              style: TextStyle(color: AppColors.textSecondary, height: 1.4),
            ),
            const SizedBox(height: 16),
            GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: 2,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 4 / 3,
              children: [
                for (var i = 0; i < _slots.length; i++)
                  _Tile(slot: _slots[i], first: i == 0, onMenu: () => _menu(i)),
                if (canAdd) _AddTile(onTap: _busy ? null : _add),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              '${_slots.length} of $_maxItems · Videos play silently, '
              'up to $_maxVideoSeconds seconds.',
              style: const TextStyle(color: AppColors.textMuted, fontSize: 12),
            ),
          ],
        ),
        bottomNavigationBar: SafeArea(
          minimum: const EdgeInsets.fromLTRB(20, 8, 20, 12),
          child: FilledButton(
            onPressed: _busy || !_dirty ? null : _save,
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.brandOrange,
              minimumSize: const Size.fromHeight(52),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            child: _busy
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Text('Save background'),
          ),
        ),
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({required this.slot, required this.first, required this.onMenu});

  final _Slot slot;
  final bool first;
  final VoidCallback onMenu;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onMenu,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (slot.isVideo)
              const ColoredBox(
                color: AppColors.vendorDark,
                child: Icon(
                  LucideIcons.circlePlay,
                  color: Colors.white,
                  size: 36,
                ),
              )
            else if (slot.path != null)
              Image.file(File(slot.path!), fit: BoxFit.cover, cacheWidth: 600)
            else
              Image.network(
                slot.url!,
                fit: BoxFit.cover,
                cacheWidth: 600,
                errorBuilder: (_, _, _) =>
                    const ColoredBox(color: AppColors.border),
              ),
            if (first)
              Positioned(
                left: 8,
                top: 8,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.vendorDark,
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: const Text(
                    'Cover',
                    style: TextStyle(color: Colors.white, fontSize: 11),
                  ),
                ),
              ),
            if (slot.isVideo)
              const Positioned(
                left: 8,
                bottom: 8,
                child: Text(
                  'Video',
                  style: TextStyle(color: Colors.white, fontSize: 11),
                ),
              ),
            const Positioned(
              right: 8,
              top: 8,
              child: Icon(
                LucideIcons.ellipsis,
                color: Colors.white,
                size: 20,
                shadows: [Shadow(blurRadius: 6)],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AddTile extends StatelessWidget {
  const _AddTile({required this.onTap});

  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.border),
        ),
        child: const Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(LucideIcons.plus, color: AppColors.brandOrange),
            SizedBox(height: 6),
            Text('Add photo or video', style: TextStyle(fontSize: 12)),
          ],
        ),
      ),
    );
  }
}
