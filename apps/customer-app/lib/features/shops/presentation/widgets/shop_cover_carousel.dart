import 'dart:async';

import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

import '../../../discovery/data/discovery_models.dart';
import '../../../home/presentation/widgets/home_card_image.dart';

/// The shop's background: swipeable photos and silent looping videos, with
/// dots. Photos advance by themselves; a video plays through once first.
class ShopCoverCarousel extends StatefulWidget {
  const ShopCoverCarousel({
    super.key,
    required this.media,
    required this.height,
    required this.imageColor,
    required this.placeholderIcon,
  });

  final List<CoverMedia> media;
  final double height;
  final Color imageColor;
  final IconData placeholderIcon;

  @override
  State<ShopCoverCarousel> createState() => _ShopCoverCarouselState();
}

class _ShopCoverCarouselState extends State<ShopCoverCarousel> {
  static const _photoTime = Duration(seconds: 4);

  final _pages = PageController();
  final _videos = <int, VideoPlayerController>{};
  Timer? _timer;
  int _index = 0;
  bool _touching = false;

  @override
  void initState() {
    super.initState();
    _enter(0);
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pages.dispose();
    for (final video in _videos.values) {
      video.dispose();
    }
    super.dispose();
  }

  void _next() {
    if (!mounted || _touching || widget.media.length < 2) return;
    final target = (_index + 1) % widget.media.length;
    _pages.animateToPage(
      target,
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeOut,
    );
  }

  /// Starts what the new page needs: a timer for a photo, playback for a video.
  Future<void> _enter(int index) async {
    _timer?.cancel();
    for (final entry in _videos.entries) {
      if (entry.key != index) entry.value.pause();
    }
    final item = widget.media[index];
    if (!item.isVideo) {
      if (widget.media.length > 1) _timer = Timer(_photoTime, _next);
      return;
    }
    var controller = _videos[index];
    if (controller == null) {
      controller = VideoPlayerController.networkUrl(Uri.parse(item.url));
      _videos[index] = controller;
      try {
        await controller.initialize();
        await controller.setVolume(0);
      } catch (_) {
        _videos.remove(index);
        await controller.dispose();
        _timer = Timer(_photoTime, _next);
        return;
      }
      if (!mounted) return;
      setState(() {});
    }
    if (_index != index) return;
    await controller.seekTo(Duration.zero);
    await controller.play();
    // Up to 15 s clips; move on once it has played through.
    _timer = Timer(
      controller.value.duration + const Duration(milliseconds: 200),
      _next,
    );
  }

  @override
  Widget build(BuildContext context) {
    final media = widget.media;
    return SizedBox(
      height: widget.height,
      width: double.infinity,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Listener(
            onPointerDown: (_) {
              _touching = true;
              _timer?.cancel();
            },
            onPointerUp: (_) {
              _touching = false;
              _enter(_index);
            },
            onPointerCancel: (_) {
              _touching = false;
              _enter(_index);
            },
            child: PageView.builder(
              controller: _pages,
              itemCount: media.length,
              onPageChanged: (i) {
                setState(() => _index = i);
                _enter(i);
              },
              itemBuilder: (context, i) {
                final item = media[i];
                if (!item.isVideo) {
                  return HomeCardImage(
                    width: double.infinity,
                    height: widget.height,
                    imageColor: widget.imageColor,
                    placeholderIcon: widget.placeholderIcon,
                    imageUrl: item.url,
                    borderRadius: BorderRadius.zero,
                  );
                }
                final video = _videos[i];
                if (video == null || !video.value.isInitialized) {
                  return ColoredBox(color: widget.imageColor);
                }
                return FittedBox(
                  fit: BoxFit.cover,
                  clipBehavior: Clip.hardEdge,
                  child: SizedBox(
                    width: video.value.size.width,
                    height: video.value.size.height,
                    child: VideoPlayer(video),
                  ),
                );
              },
            ),
          ),
          if (media.length > 1)
            Positioned(
              left: 0,
              right: 0,
              bottom: 10,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 0; i < media.length; i++)
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      margin: const EdgeInsets.symmetric(horizontal: 2.5),
                      width: i == _index ? 16 : 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: i == _index ? Colors.white : Colors.white54,
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
