import 'dart:async';

import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

import '../../../core/theme/app_colors.dart';
import '../../vendor/domain/vendor_profile.dart';

/// The shop background on the Store tab: swipe through every photo and video
/// customers see. Photos advance by themselves; a video plays through first.
class StoreCoverCarousel extends StatefulWidget {
  const StoreCoverCarousel({super.key, required this.media});

  final List<CoverMediaItem> media;

  @override
  State<StoreCoverCarousel> createState() => _StoreCoverCarouselState();
}

class _StoreCoverCarouselState extends State<StoreCoverCarousel> {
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
  void didUpdateWidget(StoreCoverCarousel old) {
    super.didUpdateWidget(old);
    if (old.media.length != widget.media.length ||
        [for (final m in old.media) m.url].join() !=
            [for (final m in widget.media) m.url].join()) {
      for (final v in _videos.values) {
        v.dispose();
      }
      _videos.clear();
      _index = 0;
      if (_pages.hasClients) _pages.jumpToPage(0);
      _enter(0);
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pages.dispose();
    for (final v in _videos.values) {
      v.dispose();
    }
    super.dispose();
  }

  void _next() {
    if (!mounted || _touching || widget.media.length < 2) return;
    _pages.animateToPage(
      (_index + 1) % widget.media.length,
      duration: const Duration(milliseconds: 450),
      curve: Curves.easeInOutCubic,
    );
  }

  Future<void> _enter(int index) async {
    _timer?.cancel();
    for (final e in _videos.entries) {
      if (e.key != index) e.value.pause();
    }
    if (widget.media.isEmpty) return;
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
    _timer = Timer(
      controller.value.duration + const Duration(milliseconds: 200),
      _next,
    );
  }

  @override
  Widget build(BuildContext context) {
    final media = widget.media;
    return Stack(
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
            physics: const BouncingScrollPhysics(),
            itemCount: media.length,
            onPageChanged: (i) {
              setState(() => _index = i);
              _enter(i);
            },
            itemBuilder: (context, i) {
              final item = media[i];
              if (!item.isVideo) {
                return Image.network(
                  item.url,
                  fit: BoxFit.cover,
                  cacheWidth: 1200,
                  gaplessPlayback: true,
                  errorBuilder: (_, _, _) =>
                      const ColoredBox(color: AppColors.vendorDark),
                );
              }
              final video = _videos[i];
              if (video == null || !video.value.isInitialized) {
                return const ColoredBox(color: AppColors.vendorDark);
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
            bottom: 8,
            child: IgnorePointer(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 0; i < media.length; i++)
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 220),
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
          ),
      ],
    );
  }
}
