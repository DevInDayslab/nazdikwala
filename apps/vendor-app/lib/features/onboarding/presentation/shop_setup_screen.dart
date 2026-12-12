import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:latlong2/latlong.dart' hide Path;
import 'package:url_launcher/url_launcher.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import '../../vendor/data/vendor_profile_local_store.dart';
import '../application/shop_location_provider.dart';
import '../application/vendor_onboarding_provider.dart';
import '../domain/onboarding_steps.dart';
import '../domain/shop_location.dart';
import 'manual_shop_location_screen.dart';
import 'store_banner_screen.dart';

class ShopSetupScreen extends ConsumerStatefulWidget {
  const ShopSetupScreen({super.key});

  @override
  ConsumerState<ShopSetupScreen> createState() => _ShopSetupScreenState();
}

class _ShopSetupScreenState extends ConsumerState<ShopSetupScreen>
    with WidgetsBindingObserver {
  late final TextEditingController _storeNameController;

  bool get _hasStoreName => _storeNameController.text.trim().isNotEmpty;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _storeNameController = TextEditingController();
    _storeNameController.addListener(() {
      if (mounted) setState(() {});
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final draftName = ref.read(vendorOnboardingDraftProvider).shopName;
      final savedName = ref
          .read(vendorProfileLocalStoreProvider)
          .loadShopName();
      final initialName = draftName?.trim().isNotEmpty == true
          ? draftName!.trim()
          : (savedName ?? '');
      if (initialName.isNotEmpty) {
        _storeNameController.text = initialName;
      }
      ref.read(shopLocationProvider.notifier).ensureDetected();
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      ref.read(shopLocationProvider.notifier).recheckAfterResume();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _storeNameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final locationState = ref.watch(shopLocationProvider);

    return PopScope(
      canPop: false,
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.dark,
        child: Scaffold(
          backgroundColor: AppColors.surface,
          body: SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                VGapPx(16),
                Padding(
                  padding: r.screenPadding,
                  child: const _StepProgress(
                    currentStep: OnboardingSteps.shopSetup,
                    totalSteps: OnboardingSteps.total,
                  ),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    padding: r.screenPadding,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        VGapPx(28),
                        Text(
                          'Tell us about your shop',
                          style: GoogleFonts.inter(
                            fontSize: r.sp(26),
                            fontWeight: FontWeight.w800,
                            color: AppColors.vendorDark,
                            height: 1.2,
                            letterSpacing: -0.4,
                          ),
                        ),
                        VGapPx(28),
                        Text(
                          'STORE NAME',
                          style: GoogleFonts.inter(
                            fontSize: r.sp(11),
                            fontWeight: FontWeight.w700,
                            color: AppColors.textMuted,
                            letterSpacing: 1.2,
                          ),
                        ),
                        VGapPx(10),
                        _StoreNameField(controller: _storeNameController),
                        VGapPx(20),
                        _LocationMapCard(state: locationState),
                        VGapPx(24),
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: r.screenPadding,
                  child: _NextButton(
                    enabled:
                        _hasStoreName &&
                        locationState.status == ShopLocationStatus.ready,
                    onPressed: () {
                      final shopName = _storeNameController.text.trim();
                      if (shopName.isEmpty) return;
                      ref
                          .read(vendorProfileLocalStoreProvider)
                          .saveShopName(shopName);
                      ref
                          .read(vendorOnboardingDraftProvider.notifier)
                          .update(
                            (draft) => draft.copyWith(shopName: shopName),
                          );
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => StoreBannerScreen(shopName: shopName),
                        ),
                      );
                    },
                  ),
                ),
                VGapPx(24),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StepProgress extends StatelessWidget {
  const _StepProgress({required this.currentStep, required this.totalSteps});

  final int currentStep;
  final int totalSteps;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Row(
      children: [
        Text(
          'Step $currentStep of $totalSteps',
          style: GoogleFonts.inter(
            fontSize: r.sp(13),
            fontWeight: FontWeight.w600,
            color: AppColors.textSecondary,
          ),
        ),
        HGapPx(12),
        Expanded(
          child: Row(
            children: List.generate(totalSteps, (index) {
              final isActive = index < currentStep;
              return Expanded(
                child: Container(
                  height: r.rh(4),
                  margin: EdgeInsets.only(left: index == 0 ? 0 : r.rw(4)),
                  decoration: BoxDecoration(
                    color: isActive
                        ? AppColors.brandOrange
                        : const Color(0xFFE5E7EB),
                    borderRadius: BorderRadius.circular(r.rw(4)),
                  ),
                ),
              );
            }),
          ),
        ),
      ],
    );
  }
}

class _StoreNameField extends StatelessWidget {
  const _StoreNameField({required this.controller});

  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return TextField(
      key: const Key('store_name_field'),
      controller: controller,
      textCapitalization: TextCapitalization.words,
      style: GoogleFonts.inter(
        fontSize: r.sp(15),
        fontWeight: FontWeight.w600,
        color: AppColors.vendorDark,
      ),
      decoration: InputDecoration(
        hintText: 'e.g. Sharma General Store',
        hintStyle: GoogleFonts.inter(
          fontSize: r.sp(15),
          fontWeight: FontWeight.w500,
          color: AppColors.textMuted,
        ),
        filled: true,
        fillColor: AppColors.surface,
        contentPadding: EdgeInsets.symmetric(
          horizontal: r.rw(16),
          vertical: r.rh(16),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(r.rw(12)),
          borderSide: const BorderSide(color: Color(0xFFD1D5DB), width: 1.2),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(r.rw(12)),
          borderSide: const BorderSide(color: AppColors.vendorDark, width: 1.5),
        ),
      ),
    );
  }
}

class _LocationMapCard extends ConsumerWidget {
  const _LocationMapCard({required this.state});

  final ShopLocationState state;

  Future<void> _openInMaps(ShopLocation location) async {
    final lat = location.latitude;
    final lng = location.longitude;
    final label = Uri.encodeComponent(location.areaLabel);
    final candidates = [
      Uri.parse('google.navigation:q=$lat,$lng'),
      Uri.parse(
        'https://www.google.com/maps/dir/?api=1&destination=$lat,$lng&travelmode=driving',
      ),
      Uri.parse('geo:$lat,$lng?q=$lat,$lng($label)'),
      Uri.parse('https://maps.apple.com/?daddr=$lat,$lng&q=$label'),
    ];

    for (final uri in candidates) {
      if (await canLaunchUrl(uri)) {
        final launched = await launchUrl(
          uri,
          mode: LaunchMode.externalApplication,
        );
        if (launched) return;
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final r = context.r;
    final location = state.location;
    final isReady =
        state.status == ShopLocationStatus.ready && location != null;

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(r.rw(16)),
        border: Border.all(color: const Color(0xFFE5E7EB)),
        boxShadow: [
          BoxShadow(
            color: AppColors.vendorDark.withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: r.rh(190),
            width: double.infinity,
            child: isReady
                ? _ShopLocationMap(
                    key: const Key('shop_location_map'),
                    location: location,
                  )
                : _MapPlaceholder(status: state.status),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(
              r.rw(16),
              r.rh(18),
              r.rw(12),
              r.rh(16),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: r.rw(28),
                      height: r.rw(28),
                      margin: EdgeInsets.only(top: r.rh(2)),
                      decoration: BoxDecoration(
                        color: isReady
                            ? AppColors.success
                            : state.isBusy
                            ? AppColors.brandOrange
                            : AppColors.error,
                        shape: BoxShape.circle,
                      ),
                      child: state.isBusy
                          ? Padding(
                              padding: EdgeInsets.all(r.rw(6)),
                              child: const CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : Icon(
                              isReady
                                  ? Icons.check_rounded
                                  : Icons.location_off_rounded,
                              size: r.sp(16),
                              color: Colors.white,
                            ),
                    ),
                    HGapPx(12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _titleFor(state),
                            style: GoogleFonts.inter(
                              fontSize: r.sp(14),
                              fontWeight: FontWeight.w700,
                              color: AppColors.vendorDark,
                              height: 1.3,
                            ),
                          ),
                          SizedBox(height: r.rh(6)),
                          Text(
                            _subtitleFor(state),
                            style: GoogleFonts.inter(
                              fontSize: r.sp(12.5),
                              fontWeight: FontWeight.w400,
                              color: AppColors.textSecondary,
                              height: 1.35,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (isReady)
                      TextButton.icon(
                        onPressed: () => _openInMaps(location),
                        style: TextButton.styleFrom(
                          foregroundColor: AppColors.brandOrange,
                          padding: EdgeInsets.symmetric(
                            horizontal: r.rw(8),
                            vertical: r.rh(6),
                          ),
                          visualDensity: VisualDensity.compact,
                        ),
                        icon: Icon(Icons.directions_rounded, size: r.sp(18)),
                        label: Text(
                          'Navigate',
                          style: GoogleFonts.inter(
                            fontSize: r.sp(13),
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                  ],
                ),
                if (state.needsLocationRecovery && !state.isBusy) ...[
                  SizedBox(height: r.rh(14)),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          key: const Key('location_retry'),
                          onPressed: () {
                            ref
                                .read(shopLocationProvider.notifier)
                                .retryDetection();
                          },
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.vendorDark,
                            side: const BorderSide(color: Color(0xFFD1D5DB)),
                            padding: EdgeInsets.symmetric(vertical: r.rh(12)),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(r.rw(10)),
                            ),
                          ),
                          child: Text(
                            switch (state.status) {
                              ShopLocationStatus.permanentlyDenied =>
                                'Open settings',
                              ShopLocationStatus.serviceDisabled => 'Turn on',
                              ShopLocationStatus.denied => 'Allow access',
                              _ => 'Retry',
                            },
                            style: GoogleFonts.inter(
                              fontSize: r.sp(13),
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                      HGapPx(10),
                      Expanded(
                        child: ElevatedButton(
                          key: const Key('location_select_manually'),
                          onPressed: () {
                            Navigator.of(context).push(
                              MaterialPageRoute<bool>(
                                builder: (_) => ManualShopLocationScreen(
                                  initialLocation: state.location,
                                ),
                              ),
                            );
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.brandOrange,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            padding: EdgeInsets.symmetric(vertical: r.rh(12)),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(r.rw(10)),
                            ),
                          ),
                          child: Text(
                            'Select manually',
                            style: GoogleFonts.inter(
                              fontSize: r.sp(13),
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _titleFor(ShopLocationState state) {
    switch (state.status) {
      case ShopLocationStatus.ready:
        return state.location?.isManual == true
            ? 'Location set'
            : 'Location detected';
      case ShopLocationStatus.requestingPermission:
        return 'Allow location access';
      case ShopLocationStatus.detecting:
        return 'Detecting your location…';
      case ShopLocationStatus.denied:
        return 'Location permission needed';
      case ShopLocationStatus.permanentlyDenied:
        return 'Location access blocked';
      case ShopLocationStatus.serviceDisabled:
        return 'Location is turned off';
      case ShopLocationStatus.error:
        return 'Couldn’t detect location';
      case ShopLocationStatus.idle:
        return 'Finding your shop location';
    }
  }

  String _subtitleFor(ShopLocationState state) {
    final location = state.location;
    if (state.status == ShopLocationStatus.ready && location != null) {
      return '${location.areaLabel} · ${location.accuracyLabel}';
    }
    return state.errorMessage ??
        'We use your GPS to place the shop pin accurately.';
  }
}

class _MapPlaceholder extends StatelessWidget {
  const _MapPlaceholder({required this.status});

  final ShopLocationStatus status;

  @override
  Widget build(BuildContext context) {
    final busy =
        status == ShopLocationStatus.detecting ||
        status == ShopLocationStatus.requestingPermission;

    return ColoredBox(
      color: const Color(0xFFF3F4F6),
      child: Center(
        child: busy
            ? const CircularProgressIndicator(color: AppColors.brandOrange)
            : const Icon(
                Icons.map_outlined,
                size: 40,
                color: AppColors.textMuted,
              ),
      ),
    );
  }
}

class _ShopLocationMap extends StatefulWidget {
  const _ShopLocationMap({super.key, required this.location});

  final ShopLocation location;

  @override
  State<_ShopLocationMap> createState() => _ShopLocationMapState();
}

class _ShopLocationMapState extends State<_ShopLocationMap> {
  late final MapController _mapController;

  LatLng get _point =>
      LatLng(widget.location.latitude, widget.location.longitude);

  @override
  void initState() {
    super.initState();
    _mapController = MapController();
  }

  @override
  void didUpdateWidget(covariant _ShopLocationMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.location.latitude != widget.location.latitude ||
        oldWidget.location.longitude != widget.location.longitude) {
      _mapController.move(_point, 16.2);
    }
  }

  @override
  void dispose() {
    _mapController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        FlutterMap(
          mapController: _mapController,
          options: MapOptions(
            initialCenter: _point,
            initialZoom: 16.2,
            minZoom: 12,
            maxZoom: 19,
            interactionOptions: const InteractionOptions(
              flags:
                  InteractiveFlag.pinchZoom |
                  InteractiveFlag.drag |
                  InteractiveFlag.doubleTapZoom,
            ),
          ),
          children: [
            TileLayer(
              urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
              userAgentPackageName: 'com.gloxal.vendor',
              maxNativeZoom: 19,
            ),
            MarkerLayer(
              markers: [
                Marker(
                  point: _point,
                  width: 48,
                  height: 56,
                  alignment: Alignment.topCenter,
                  child: const _ShopMapPin(),
                ),
              ],
            ),
          ],
        ),
        Positioned(
          right: 10,
          bottom: 10,
          child: Material(
            color: Colors.white,
            elevation: 2,
            borderRadius: BorderRadius.circular(8),
            child: InkWell(
              onTap: () => _mapController.move(_point, 16.2),
              borderRadius: BorderRadius.circular(8),
              child: const Padding(
                padding: EdgeInsets.all(8),
                child: Icon(
                  Icons.my_location_rounded,
                  size: 18,
                  color: AppColors.vendorDark,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _ShopMapPin extends StatelessWidget {
  const _ShopMapPin();

  @override
  Widget build(BuildContext context) {
    return Column(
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
                color: AppColors.brandOrange.withValues(alpha: 0.35),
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
        CustomPaint(size: const Size(12, 8), painter: _PinPointerPainter()),
      ],
    );
  }
}

class _PinPointerPainter extends CustomPainter {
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

class _NextButton extends StatelessWidget {
  const _NextButton({required this.onPressed, required this.enabled});

  final VoidCallback onPressed;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return SizedBox(
      width: double.infinity,
      height: r.rh(54),
      child: ElevatedButton(
        onPressed: enabled ? onPressed : null,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.vendorDark,
          disabledBackgroundColor: AppColors.vendorDark.withValues(alpha: 0.45),
          foregroundColor: Colors.white,
          disabledForegroundColor: Colors.white.withValues(alpha: 0.6),
          elevation: 0,
          shadowColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(r.radiusMd),
          ),
          textStyle: GoogleFonts.inter(
            fontSize: r.sp(16),
            fontWeight: FontWeight.w700,
          ),
        ),
        child: const Text('Next'),
      ),
    );
  }
}
