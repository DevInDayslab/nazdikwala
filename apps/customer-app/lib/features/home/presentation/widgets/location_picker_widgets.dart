import 'package:flutter/cupertino.dart' show CupertinoIcons;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_responsive.dart';
import '../../../../core/location/place_suggestion.dart';
import '../../../onboarding/domain/onboarding_state.dart';
import '../../../profile/data/profile_models.dart';

String locationPickerTitle(OnboardingState location) {
  if (location.hasUserChosenLocation && location.addressLabel.isNotEmpty) {
    return location.addressLabel;
  }
  if (location.hasUserChosenLocation && location.street.isNotEmpty) {
    return location.street;
  }
  return 'Set your location';
}

String locationPickerSubtitle(OnboardingState location) {
  if (!location.hasUserChosenLocation) {
    return 'Enable GPS or search an area';
  }
  final parts = [
    if (location.houseNumber.isNotEmpty) location.houseNumber,
    if (location.street.isNotEmpty) location.street,
    if (location.city.isNotEmpty) location.city,
  ];
  if (parts.isEmpty) {
    return 'Enable GPS or search an area';
  }
  return parts.join(', ');
}

class LocationPickerHeader extends StatelessWidget {
  const LocationPickerHeader({
    super.key,
    required this.title,
    required this.subtitle,
    this.onClose,
  });

  final String title;
  final String subtitle;
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Padding(
      padding: EdgeInsets.fromLTRB(r.rw(16), r.rh(8), r.rw(16), 0),
      child: Row(
        children: [
          if (onClose != null)
            _RoundIconButton(
              key: const Key('location-picker-close'),
              icon: CupertinoIcons.back,
              onTap: onClose!,
            )
          else
            SizedBox(width: r.rw(38), height: r.rw(38)),
          HGapPx(12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.figtree(
                    fontSize: r.sp(18),
                    fontWeight: FontWeight.w800,
                    color: AppColors.homeNavy,
                  ),
                ),
                VGapPx(2),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.figtree(
                    fontSize: r.sp(12),
                    fontWeight: FontWeight.w500,
                    color: AppColors.textMuted,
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

class LocationPickerSearchField extends StatelessWidget {
  const LocationPickerSearchField({
    super.key,
    required this.controller,
    required this.onChanged,
  });

  final TextEditingController controller;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Padding(
      padding: EdgeInsets.fromLTRB(r.rw(16), r.rh(16), r.rw(16), 0),
      child: TextField(
        key: const Key('location-picker-search'),
        controller: controller,
        onChanged: onChanged,
        textInputAction: TextInputAction.search,
        style: GoogleFonts.figtree(
          fontSize: r.sp(14),
          fontWeight: FontWeight.w500,
          color: AppColors.textPrimary,
        ),
        decoration: InputDecoration(
          hintText: 'Start typing your location',
          hintStyle: GoogleFonts.figtree(
            fontSize: r.sp(14),
            fontWeight: FontWeight.w400,
            color: AppColors.textMuted,
          ),
          prefixIcon: Icon(
            LucideIcons.mapPin,
            size: r.sp(18),
            color: AppColors.brandOrange,
          ),
          filled: true,
          fillColor: AppColors.homeBg,
          contentPadding: EdgeInsets.symmetric(
            horizontal: r.rw(14),
            vertical: r.rh(12),
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(r.rw(14)),
            borderSide: BorderSide(
              color: AppColors.border.withValues(alpha: 0.9),
            ),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(r.rw(14)),
            borderSide: BorderSide(
              color: AppColors.border.withValues(alpha: 0.9),
            ),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(r.rw(14)),
            borderSide: const BorderSide(color: AppColors.homeNavActive),
          ),
        ),
      ),
    );
  }
}

class LocationPickerDetectButton extends StatelessWidget {
  const LocationPickerDetectButton({
    super.key,
    required this.onTap,
    this.isLoading = false,
  });

  final VoidCallback onTap;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final radius = BorderRadius.circular(r.radiusMd);

    return Padding(
      padding: EdgeInsets.fromLTRB(r.rw(16), r.rh(14), r.rw(16), 0),
      child: Material(
        color: AppColors.homeNavActive,
        borderRadius: radius,
        child: InkWell(
          onTap: isLoading ? null : onTap,
          borderRadius: radius,
          child: SizedBox(
            height: r.rh(48),
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: r.rw(16)),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Auto-detect current location',
                      style: GoogleFonts.figtree(
                        fontSize: r.sp(14),
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  if (isLoading)
                    SizedBox(
                      width: r.rw(18),
                      height: r.rw(18),
                      child: const CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  else
                    Icon(
                      LucideIcons.locateFixed,
                      size: r.sp(18),
                      color: Colors.white,
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class LocationPickerSectionLabel extends StatelessWidget {
  const LocationPickerSectionLabel({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Padding(
      padding: EdgeInsets.fromLTRB(r.rw(16), r.rh(22), r.rw(16), r.rh(6)),
      child: Text(
        label,
        style: GoogleFonts.figtree(
          fontSize: r.sp(11),
          fontWeight: FontWeight.w700,
          letterSpacing: 0.8,
          color: AppColors.textMuted,
        ),
      ),
    );
  }
}

class LocationPickerAddressTile extends StatelessWidget {
  const LocationPickerAddressTile({
    super.key,
    required this.address,
    required this.distanceLabel,
    required this.onTap,
  });

  final SavedAddress address;
  final String distanceLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return _LocationListTile(
      icon: LucideIcons.mapPin,
      title: address.label,
      subtitle: address.fullLine,
      distanceLabel: distanceLabel,
      onTap: onTap,
    );
  }
}

class LocationPickerLocalityTile extends StatelessWidget {
  const LocationPickerLocalityTile({
    super.key,
    required this.suggestion,
    required this.onTap,
  });

  final PlaceSuggestion suggestion;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return _LocationListTile(
      icon: LucideIcons.trendingUp,
      title: suggestion.title,
      subtitle: suggestion.subtitle,
      distanceLabel: '',
      onTap: onTap,
    );
  }
}

class LocationPickerEmptyHint extends StatelessWidget {
  const LocationPickerEmptyHint({super.key, required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Padding(
      padding: EdgeInsets.fromLTRB(r.rw(16), r.rh(8), r.rw(16), r.rh(4)),
      child: Text(
        message,
        style: GoogleFonts.figtree(
          fontSize: r.sp(13),
          fontWeight: FontWeight.w500,
          color: AppColors.textMuted,
        ),
      ),
    );
  }
}

class _LocationListTile extends StatelessWidget {
  const _LocationListTile({
    required this.icon,
    required this.title,
    required this.distanceLabel,
    required this.onTap,
    this.subtitle,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final String distanceLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: r.rw(16),
            vertical: r.rh(12),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: EdgeInsets.only(top: r.rh(2)),
                child: Icon(
                  icon,
                  size: r.sp(18),
                  color: AppColors.textSecondary,
                ),
              ),
              HGapPx(12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.figtree(
                              fontSize: r.sp(14),
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                        if (distanceLabel.isNotEmpty) ...[
                          HGapPx(8),
                          Text(
                            distanceLabel,
                            style: GoogleFonts.figtree(
                              fontSize: r.sp(12),
                              fontWeight: FontWeight.w600,
                              color: AppColors.textMuted,
                            ),
                          ),
                        ],
                      ],
                    ),
                    if (subtitle != null) ...[
                      VGapPx(4),
                      Text(
                        subtitle!,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.figtree(
                          fontSize: r.sp(12),
                          fontWeight: FontWeight.w400,
                          color: AppColors.textMuted,
                          height: 1.35,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RoundIconButton extends StatelessWidget {
  const _RoundIconButton({super.key, required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: Container(
          width: r.rw(38),
          height: r.rw(38),
          decoration: BoxDecoration(
            color: AppColors.homeBg,
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.border.withValues(alpha: 0.8)),
          ),
          child: Icon(icon, size: r.sp(18), color: AppColors.homeNavy),
        ),
      ),
    );
  }
}
