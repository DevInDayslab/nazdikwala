import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_responsive.dart';
import '../../../../core/theme/app_text.dart';
import '../../../home/presentation/widgets/home_card_image.dart';

/// Full-screen photos: swipe between them, pinch to zoom. Returns the index
/// that was showing when it closed.
Future<int?> showProductPhotoViewer(
  BuildContext context, {
  required List<String> photos,
  int initialIndex = 0,
}) {
  return Navigator.of(context, rootNavigator: true).push<int>(
    MaterialPageRoute(
      fullscreenDialog: true,
      builder: (_) =>
          _ProductPhotoViewer(photos: photos, initialIndex: initialIndex),
    ),
  );
}

class _ProductPhotoViewer extends StatefulWidget {
  const _ProductPhotoViewer({required this.photos, required this.initialIndex});

  final List<String> photos;
  final int initialIndex;

  @override
  State<_ProductPhotoViewer> createState() => _ProductPhotoViewerState();
}

class _ProductPhotoViewerState extends State<_ProductPhotoViewer> {
  late final PageController _controller = PageController(
    initialPage: widget.initialIndex,
  );
  late int _index = widget.initialIndex;

  /// A zoomed photo pans instead of turning the page.
  bool _zoomed = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final size = MediaQuery.sizeOf(context);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) Navigator.of(context).pop(_index);
      },
      child: Scaffold(
        backgroundColor: AppColors.surface,
        body: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: EdgeInsets.symmetric(horizontal: r.rw(8)),
                child: Row(
                  children: [
                    IconButton(
                      key: const Key('photo-viewer-close'),
                      tooltip: 'Close',
                      onPressed: () => Navigator.of(context).pop(_index),
                      icon: const Icon(LucideIcons.x, color: AppColors.navy),
                    ),
                    const Spacer(),
                    if (widget.photos.length > 1)
                      Padding(
                        padding: EdgeInsets.only(right: r.rw(12)),
                        child: Text(
                          '${_index + 1} / ${widget.photos.length}',
                          style: AppText.label(context, color: AppColors.navy),
                        ),
                      ),
                  ],
                ),
              ),
              Expanded(
                child: PageView.builder(
                  controller: _controller,
                  physics: _zoomed
                      ? const NeverScrollableScrollPhysics()
                      : null,
                  itemCount: widget.photos.length,
                  onPageChanged: (value) => setState(() => _index = value),
                  itemBuilder: (context, index) => _Zoomable(
                    onZoomChanged: (zoomed) => setState(() => _zoomed = zoomed),
                    child: cachedRemoteImage(
                      context: context,
                      url: widget.photos[index],
                      width: size.width,
                      height: size.height,
                      fit: BoxFit.contain,
                      error: const Icon(
                        LucideIcons.imageOff,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Zoomable extends StatefulWidget {
  const _Zoomable({required this.child, required this.onZoomChanged});

  final Widget child;
  final ValueChanged<bool> onZoomChanged;

  @override
  State<_Zoomable> createState() => _ZoomableState();
}

class _ZoomableState extends State<_Zoomable> {
  final _transform = TransformationController();

  @override
  void dispose() {
    _transform.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return InteractiveViewer(
      transformationController: _transform,
      maxScale: 4,
      onInteractionEnd: (_) =>
          widget.onZoomChanged(_transform.value.getMaxScaleOnAxis() > 1.01),
      child: Center(child: widget.child),
    );
  }
}
