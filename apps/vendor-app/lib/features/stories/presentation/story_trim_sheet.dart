import 'dart:io';

import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

import '../../../core/theme/app_colors.dart';

/// Longest story video, in seconds.
const storyMaxVideoSeconds = 60;

/// A chosen part of a video, in seconds.
class VideoTrim {
  const VideoTrim(this.start, this.end);
  final double start;
  final double end;
  int get startSeconds => start.floor();
  int get durationSeconds =>
      (end - start).ceil().clamp(1, storyMaxVideoSeconds);
}

/// Previews [path] and lets the vendor pick up to a minute of it, like
/// WhatsApp's trimmer. Pops a [VideoTrim], or null if cancelled.
Future<VideoTrim?> showStoryTrimSheet(BuildContext context, String path) {
  return showModalBottomSheet<VideoTrim>(
    context: context,
    isScrollControlled: true,
    isDismissible: false,
    enableDrag: false,
    backgroundColor: AppColors.vendorDark,
    builder: (_) => _TrimSheet(path: path),
  );
}

class _TrimSheet extends StatefulWidget {
  const _TrimSheet({required this.path});

  final String path;

  @override
  State<_TrimSheet> createState() => _TrimSheetState();
}

class _TrimSheetState extends State<_TrimSheet> {
  late final VideoPlayerController _player;
  var _ready = false;
  var _total = 1.0;
  var _range = const RangeValues(0, 1);

  @override
  void initState() {
    super.initState();
    _player = VideoPlayerController.file(File(widget.path));
    _player.initialize().then((_) async {
      if (!mounted) return;
      _total = _player.value.duration.inMilliseconds / 1000;
      _range = RangeValues(0, _total.clamp(1, storyMaxVideoSeconds).toDouble());
      await _player.setVolume(0);
      await _player.play();
      _player.addListener(_loopInRange);
      setState(() => _ready = true);
    });
  }

  void _loopInRange() {
    final at = _player.value.position.inMilliseconds / 1000;
    if (at >= _range.end || at < _range.start - 0.5) {
      _player.seekTo(Duration(milliseconds: (_range.start * 1000).round()));
    }
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  void _onChanged(RangeValues next) {
    var start = next.start;
    var end = next.end;
    // At most a minute, at least a second.
    if (end - start > storyMaxVideoSeconds) {
      if (start != _range.start) {
        end = start + storyMaxVideoSeconds;
      } else {
        start = end - storyMaxVideoSeconds;
      }
    }
    if (end - start < 1) {
      if (start != _range.start) {
        start = end - 1;
      } else {
        end = start + 1;
      }
    }
    start = start.clamp(0, _total);
    end = end.clamp(0, _total);
    final movedStart = start != _range.start;
    setState(() => _range = RangeValues(start, end));
    _player.seekTo(
      Duration(milliseconds: ((movedStart ? start : end - 0.5) * 1000).round()),
    );
  }

  String _clock(double seconds) {
    final s = seconds.round();
    return '${s ~/ 60}:${(s % 60).toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final length = _range.end - _range.start;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.sizeOf(context).height * 0.5,
              ),
              child: _ready
                  ? AspectRatio(
                      aspectRatio: _player.value.aspectRatio,
                      child: VideoPlayer(_player),
                    )
                  : const SizedBox(
                      height: 200,
                      child: Center(
                        child: CircularProgressIndicator(color: Colors.white),
                      ),
                    ),
            ),
            const SizedBox(height: 12),
            if (_ready && _total > 1)
              RangeSlider(
                values: _range,
                min: 0,
                max: _total,
                activeColor: AppColors.brandOrange,
                inactiveColor: Colors.white24,
                onChanged: _onChanged,
              ),
            Text(
              _total > storyMaxVideoSeconds
                  ? '${_clock(length)} selected. Stories can be up to 1:00.'
                  : '${_clock(length)} selected',
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white70),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text(
                    'Cancel',
                    style: TextStyle(color: Colors.white),
                  ),
                ),
                const Spacer(),
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.brandOrange,
                  ),
                  onPressed: _ready
                      ? () => Navigator.of(
                          context,
                        ).pop(VideoTrim(_range.start, _range.end))
                      : null,
                  child: const Text('Done'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
