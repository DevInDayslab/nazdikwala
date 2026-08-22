import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:latlong2/latlong.dart' hide Path;

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import '../application/shop_location_provider.dart';
import '../domain/shop_location.dart';

/// Default map center when GPS is unavailable (central India).
const LatLng kManualLocationFallback = LatLng(23.2599, 77.4126);

/// Full-screen map picker: pan the map under a fixed pin, then confirm.
class ManualShopLocationScreen extends ConsumerStatefulWidget {
  const ManualShopLocationScreen({
    super.key,
    this.initialLocation,
  });

  final ShopLocation? initialLocation;

  @override
  ConsumerState<ManualShopLocationScreen> createState() =>
      _ManualShopLocationScreenState();
}

class _ManualShopLocationScreenState
    extends ConsumerState<ManualShopLocationScreen> {
  late final MapController _mapController;
  late LatLng _center;
  var _saving = false;

  @override
  void initState() {
    super.initState();
    final initial = widget.initialLocation;
    _center = initial != null
        ? LatLng(initial.latitude, initial.longitude)
        : kManualLocationFallback;
    _mapController = MapController();
  }

  @override
  void dispose() {
    _mapController.dispose();
    super.dispose();
  }

  Future<void> _confirm() async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      await ref.read(shopLocationProvider.notifier).setManualLocation(
            latitude: _center.latitude,
            longitude: _center.longitude,
          );
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on Object {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not save this pin. Try again.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: AppColors.surface,
        body: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: EdgeInsets.fromLTRB(
                  r.rw(8),
                  r.rh(8),
                  r.rw(16),
                  r.rh(8),
                ),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: _saving ? null : () => Navigator.of(context).pop(false),
                      icon: const Icon(Icons.close_rounded),
                      color: AppColors.vendorDark,
                    ),
                    Expanded(
                      child: Text(
                        'Pin your shop',
                        style: GoogleFonts.inter(
                          fontSize: r.sp(18),
                          fontWeight: FontWeight.w800,
                          color: AppColors.vendorDark,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: r.rw(20)),
                child: Text(
                  'Move the map so the pin sits on your storefront, then confirm.',
                  style: GoogleFonts.inter(
                    fontSize: r.sp(13.5),
                    fontWeight: FontWeight.w400,
                    color: AppColors.textSecondary,
                    height: 1.4,
                  ),
                ),
              ),
              VGapPx(12),
              Expanded(
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    FlutterMap(
                      mapController: _mapController,
                      options: MapOptions(
                        initialCenter: _center,
                        initialZoom: 16.2,
                        minZoom: 5,
                        maxZoom: 19,
                        onPositionChanged: (camera, hasGesture) {
                          _center = camera.center;
                        },
                        interactionOptions: const InteractionOptions(
                          flags: InteractiveFlag.pinchZoom |
                              InteractiveFlag.drag |
                              InteractiveFlag.doubleTapZoom,
                        ),
                      ),
                      children: [
                        TileLayer(
                          urlTemplate:
                              'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                          userAgentPackageName: 'com.nazdikwala.vendor',
                          maxNativeZoom: 19,
                        ),
                      ],
                    ),
                    IgnorePointer(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: AppColors.brandOrange,
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.white, width: 3),
                              boxShadow: [
                                BoxShadow(
                                  color: AppColors.brandOrange
                                      .withValues(alpha: 0.35),
                                  blurRadius: 10,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: const Icon(
                              Icons.storefront_rounded,
                              size: 16,
                              color: Colors.white,
                            ),
                          ),
                          CustomPaint(
                            size: const Size(12, 8),
                            painter: _ManualPinPointerPainter(),
                          ),
                          const SizedBox(height: 36),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: r.screenPadding,
                child: SizedBox(
                  width: double.infinity,
                  height: r.rh(54),
                  child: ElevatedButton(
                    key: const Key('confirm_manual_location'),
                    onPressed: _saving ? null : _confirm,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.vendorDark,
                      disabledBackgroundColor:
                          AppColors.vendorDark.withValues(alpha: 0.45),
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(r.radiusMd),
                      ),
                      textStyle: GoogleFonts.inter(
                        fontSize: r.sp(16),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    child: _saving
                        ? SizedBox(
                            width: r.rw(22),
                            height: r.rw(22),
                            child: const CircularProgressIndicator(
                              strokeWidth: 2.2,
                              color: Colors.white,
                            ),
                          )
                        : const Text('Use this location'),
                  ),
                ),
              ),
              VGapPx(16),
            ],
          ),
        ),
      ),
    );
  }
}

class _ManualPinPointerPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width / 2, size.height)
      ..lineTo(size.width, 0)
      ..close();
    canvas.drawPath(path, Paint()..color = AppColors.brandOrange);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
