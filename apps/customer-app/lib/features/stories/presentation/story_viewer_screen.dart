import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:story_view/story_view.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import '../../profile/data/report_repository.dart';
import '../../shops/presentation/shop_navigation.dart';
import '../data/stories.dart';
import 'story_overlay_layer.dart';
import 'story_widgets.dart';

/// How long each story stays up, as on Instagram.
const _storyDuration = Duration(seconds: 5);

Future<void> openStories(
  BuildContext context,
  List<ShopStories> shops,
  int index,
) async {
  final vendorId = await Navigator.of(context, rootNavigator: true)
      .push<String>(
        MaterialPageRoute(
          fullscreenDialog: true,
          builder: (_) => StoryViewerScreen(shops: shops, initialShop: index),
        ),
      );
  // Opened from the caller, so the shop page lands on the app's own stack.
  if (vendorId != null && context.mounted) openShopDetail(context, vendorId);
}

/// Plays each shop's stories in turn. Tap the right to go on and the left to
/// go back, swipe sideways to skip a shop, hold to pause, swipe down to close.
class StoryViewerScreen extends ConsumerStatefulWidget {
  const StoryViewerScreen({
    super.key,
    required this.shops,
    required this.initialShop,
  });

  final List<ShopStories> shops;
  final int initialShop;

  @override
  ConsumerState<StoryViewerScreen> createState() => _StoryViewerScreenState();
}

class _StoryViewerScreenState extends ConsumerState<StoryViewerScreen> {
  late var _shopIndex = widget.initialShop;
  var _controller = StoryController();
  late List<StoryItem> _items = _buildItems();
  var _index = 0;

  ShopStories get _shop => widget.shops[_shopIndex];

  List<StoryItem> _buildItems() => [
    for (final story in _shop.stories) _item(story),
  ];

  StoryItem _item(Story story) {
    const style = TextStyle(color: Colors.white, fontSize: 18, height: 1.35);
    if (story.isVideo) {
      return StoryItem.pageVideo(
        story.videoUrl,
        controller: _controller,
        caption: story.text.isEmpty
            ? null
            : Text(story.text, textAlign: TextAlign.center, style: style),
        duration: story.videoDuration,
      );
    }
    if (!story.isImage) {
      return StoryItem.text(
        // Text placed freely is drawn by the overlay layer instead.
        title: story.overlays.isEmpty ? story.text : '',
        backgroundColor: story.color,
        textStyle: style.copyWith(fontSize: 26, fontWeight: FontWeight.w700),
        duration: _storyDuration,
      );
    }
    return StoryItem.pageImage(
      url: story.imageUrl,
      controller: _controller,
      // The whole photo, whatever its shape; never cropped.
      imageFit: BoxFit.contain,
      caption: story.text.isEmpty
          ? null
          : Text(story.text, textAlign: TextAlign.center, style: style),
      // Clear of the Visit Shop button.
      captionOuterPadding: const EdgeInsets.only(bottom: 110),
      duration: _storyDuration,
    );
  }

  /// Moves to another shop, closing once past the last one.
  void _showShop(int index) {
    if (!mounted) return;
    if (index >= widget.shops.length) return _close();
    if (index < 0) return;
    final old = _controller;
    setState(() {
      _shopIndex = index;
      _index = 0;
      _controller = StoryController();
      _items = _buildItems();
    });
    // The outgoing view still listens until this frame is done.
    WidgetsBinding.instance.addPostFrameCallback((_) => old.dispose());
  }

  void _previous() {
    if (_index == 0 && _shopIndex > 0) return _showShop(_shopIndex - 1);
    _controller.previous();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _close([String? visitVendorId]) {
    if (!mounted) return;
    final route = ModalRoute.of(context)!;
    // A prompt may be open above the story; a plain pop would close that.
    if (route.isCurrent) {
      Navigator.of(context).pop(visitVendorId);
    } else {
      Navigator.of(context).removeRoute(route);
    }
  }

  Future<void> _report() async {
    _controller.pause();
    final shop = _shop;
    final story = shop.stories[_index];
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Report this story?'),
        content: const Text('Our team will review it.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Report'),
          ),
        ],
      ),
    );
    if (!mounted) return;
    if (confirmed == true) {
      final messenger = ScaffoldMessenger.of(context);
      var message = 'Thanks. We will take a look.';
      try {
        await ref
            .read(reportRepositoryProvider)
            .createReport(
              reason: ShopReportReasonApi.other,
              vendorId: shop.vendorId,
              details: 'Story ${story.id}',
            );
      } catch (_) {
        message = 'Could not send the report. Sign in and try again.';
      }
      messenger.showSnackBar(SnackBar(content: Text(message)));
    }
    _controller.play();
  }

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: Colors.black,
        body: Stack(
          children: [
            // A fresh player for each shop.
            KeyedSubtree(
              key: ValueKey(_shop.vendorId),
              child: StoryView(
                storyItems: _items,
                controller: _controller,
                onComplete: () => _showShop(_shopIndex + 1),
                onStoryShow: (item, index) {
                  _index = index;
                  // Reported while building, so refresh the header afterwards.
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (mounted) setState(() {});
                  });
                },
                indicatorOuterPadding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                indicatorColor: Colors.white30,
                indicatorForegroundColor: Colors.white,
                indicatorHeight: IndicatorHeight.small,
              ),
            ),
            Positioned.fill(
              child: StoryOverlayLayer(
                overlays: _index < _shop.stories.length
                    ? _shop.stories[_index].overlays
                    : const [],
              ),
            ),
            // Our own gestures, so they can cross from one shop to the next.
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapUp: (details) {
                  final width = MediaQuery.sizeOf(context).width;
                  if (details.localPosition.dx < width / 3) {
                    _previous();
                  } else {
                    _controller.next();
                  }
                },
                onLongPressStart: (_) => _controller.pause(),
                onLongPressEnd: (_) => _controller.play(),
                onHorizontalDragEnd: (details) {
                  final velocity = details.primaryVelocity ?? 0;
                  if (velocity < -200) _showShop(_shopIndex + 1);
                  if (velocity > 200) _showShop(_shopIndex - 1);
                },
                onVerticalDragEnd: (details) {
                  if ((details.primaryVelocity ?? 0) > 200) _close();
                },
              ),
            ),
            // Keeps the header readable over a bright photo.
            const Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: 150,
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Colors.black45, Colors.transparent],
                    ),
                  ),
                ),
              ),
            ),
            SafeArea(
              child: Column(
                children: [
                  Padding(
                    // Just under the progress bar.
                    padding: const EdgeInsets.fromLTRB(12, 18, 4, 0),
                    child: Row(
                      children: [
                        Expanded(
                          child: InkWell(
                            onTap: () => _close(_shop.vendorId),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 6),
                              child: Row(
                                children: [
                                  ShopAvatar(url: _shop.imageUrl, size: 36),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text.rich(
                                      TextSpan(
                                        text: _shop.vendorName,
                                        children: [
                                          TextSpan(
                                            text:
                                                '  ${_shop.stories[_index].age}',
                                            style: const TextStyle(
                                              color: Colors.white70,
                                              fontWeight: FontWeight.w400,
                                            ),
                                          ),
                                        ],
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 15,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: 'Report story',
                          color: Colors.white,
                          icon: const Icon(LucideIcons.flag),
                          onPressed: _report,
                        ),
                        IconButton(
                          tooltip: 'Close',
                          color: Colors.white,
                          icon: const Icon(LucideIcons.x),
                          onPressed: () => _close(),
                        ),
                      ],
                    ),
                  ),
                  const Spacer(),
                  Padding(
                    padding: EdgeInsets.only(bottom: r.rw(16)),
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: AppColors.navy,
                        minimumSize: Size(r.rw(200), 48),
                      ),
                      onPressed: () => _close(_shop.vendorId),
                      icon: const Icon(LucideIcons.store),
                      label: const Text('Visit Shop'),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
