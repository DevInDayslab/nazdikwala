import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_responsive.dart';
import '../../../../core/widgets/app_back_button.dart';
import '../../data/events_repository.dart';
import '../events_filters.dart';
import '../../../home/presentation/widgets/home_card_image.dart';
import '../../../home/presentation/widgets/home_category_row.dart';

class EventsDiscoveryHeader extends StatelessWidget {
  const EventsDiscoveryHeader({
    super.key,
    required this.locationLabel,
    this.onLocationTap,
  });

  final String locationLabel;
  final VoidCallback? onLocationTap;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Padding(
      padding: r.headerPadding(),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const AppBackButton(),
          SizedBox(width: r.headerBackGap),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Fun & Events',
                  style: GoogleFonts.figtree(
                    fontSize: r.sp(22),
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                    height: 1.15,
                  ),
                ),
                const VGapPx(2),
                Text(
                  'Discover events, activities & experiences near you',
                  style: GoogleFonts.figtree(
                    fontSize: r.sp(13),
                    color: AppColors.textMuted,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
          const HGapPx(8),
          _NearbyPill(label: locationLabel, onTap: onLocationTap),
        ],
      ),
    );
  }
}

class _NearbyPill extends StatelessWidget {
  const _NearbyPill({required this.label, this.onTap});

  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final text = label.isEmpty ? 'Nearby' : label;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(r.radiusXl),
        child: Ink(
          padding: EdgeInsets.symmetric(
            horizontal: r.rw(10),
            vertical: r.rh(8),
          ),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(r.radiusXl),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                LucideIcons.mapPin,
                size: r.iconSm,
                color: AppColors.categoryFun,
              ),
              HGapPx(r.rw(4)),
              ConstrainedBox(
                constraints: BoxConstraints(maxWidth: r.rw(72)),
                child: Text(
                  text,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.figtree(
                    fontSize: r.sp(12),
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              HGapPx(r.rw(2)),
              Icon(
                LucideIcons.chevronDown,
                size: r.iconSm,
                color: AppColors.textMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class EventsHeroCard extends StatelessWidget {
  const EventsHeroCard({super.key, this.onExplore});

  final VoidCallback? onExplore;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Padding(
      padding: r.screenPadding.copyWith(top: r.rh(12)),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(r.radiusLg),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFEDE9FE), Color(0xFFF5F3FF)],
          ),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(r.radiusLg),
          child: Stack(
            children: [
              Positioned(
                right: -r.rw(8),
                bottom: -r.rh(8),
                child: Image.asset(
                  'assets/images/categories/events.jpg',
                  width: r.rw(140),
                  height: r.rw(140),
                  fit: BoxFit.contain,
                  errorBuilder: (_, _, _) => const SizedBox.shrink(),
                ),
              ),
              Padding(
                padding: EdgeInsets.all(r.rw(18)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Discover Fun Around You',
                      style: GoogleFonts.figtree(
                        fontSize: r.sp(18),
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    VGapPx(r.rh(6)),
                    Text(
                      'Events, activities, meetups and more nearby.',
                      style: GoogleFonts.figtree(
                        fontSize: r.sp(13),
                        color: AppColors.textSecondary,
                        height: 1.35,
                      ),
                    ),
                    VGapPx(r.rh(14)),
                    FilledButton.icon(
                      onPressed: onExplore,
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.categoryFun,
                        foregroundColor: Colors.white,
                        padding: EdgeInsets.symmetric(
                          horizontal: r.rw(16),
                          vertical: r.rh(10),
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(r.radiusMd),
                        ),
                      ),
                      icon: Icon(LucideIcons.arrowRight, size: r.iconSm),
                      label: Text(
                        'Explore Events',
                        style: GoogleFonts.figtree(
                          fontWeight: FontWeight.w700,
                          fontSize: r.sp(13),
                        ),
                      ),
                    ),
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

class EventsCategoryCarousel extends StatelessWidget {
  const EventsCategoryCarousel({
    super.key,
    required this.selected,
    required this.onSelected,
  });

  final EventDiscoveryCategory selected;
  final ValueChanged<EventDiscoveryCategory> onSelected;

  static const _items = [
    (
      EventDiscoveryCategory.all,
      'All',
      LucideIcons.layoutGrid,
      AppColors.categoryFun,
      AppColors.categoryFunBg,
    ),
    (
      EventDiscoveryCategory.music,
      'Music',
      LucideIcons.music,
      Color(0xFFEC4899),
      Color(0xFFFCE4EC),
    ),
    (
      EventDiscoveryCategory.comedy,
      'Comedy',
      LucideIcons.drama,
      Color(0xFFF97316),
      Color(0xFFFFF3E0),
    ),
    (
      EventDiscoveryCategory.adventure,
      'Adventure',
      LucideIcons.mountain,
      Color(0xFF22C55E),
      Color(0xFFE8F5E9),
    ),
    (
      EventDiscoveryCategory.workshops,
      'Workshops',
      LucideIcons.calendar,
      Color(0xFF3B82F6),
      Color(0xFFEFF6FF),
    ),
    (
      EventDiscoveryCategory.sports,
      'Sports',
      LucideIcons.trophy,
      AppColors.categoryJobs,
      AppColors.categoryJobsBg,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final rowItems = [
      for (final item in _items)
        HomeCategoryItem(
          icon: item.$3,
          label: item.$2,
          iconColor: item.$4,
          iconBgColor: item.$5,
          onTap: () => onSelected(item.$1),
        ),
    ];
    final selectedIndex = _items.indexWhere((e) => e.$1 == selected);

    return Padding(
      padding: EdgeInsets.only(top: r.rh(16)),
      child: HomeCategoryRow(
        items: rowItems,
        selectedIndex: selectedIndex < 0 ? 0 : selectedIndex,
      ),
    );
  }
}

class EventsFilterBar extends StatelessWidget {
  const EventsFilterBar({
    super.key,
    required this.distanceLabel,
    required this.dateLabel,
    required this.priceLabel,
    required this.onDistanceTap,
    required this.onDateTap,
    required this.onPriceTap,
    this.onFiltersTap,
  });

  final String distanceLabel;
  final String dateLabel;
  final String priceLabel;
  final VoidCallback onDistanceTap;
  final VoidCallback onDateTap;
  final VoidCallback onPriceTap;
  final VoidCallback? onFiltersTap;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      physics: const BouncingScrollPhysics(),
      padding: EdgeInsets.fromLTRB(
        r.screenPadding.left,
        r.rh(14),
        r.screenPadding.right,
        0,
      ),
      child: Row(
        children: [
          _OutlineChip(
            icon: LucideIcons.slidersHorizontal,
            label: 'Filters',
            onTap: onFiltersTap ?? onDateTap,
          ),
          const HGapPx(8),
          _OutlineChip(
            icon: LucideIcons.mapPin,
            label: distanceLabel,
            showChevron: true,
            onTap: onDistanceTap,
          ),
          const HGapPx(8),
          _OutlineChip(
            icon: LucideIcons.calendar,
            label: dateLabel,
            showChevron: true,
            onTap: onDateTap,
          ),
          const HGapPx(8),
          _OutlineChip(
            icon: LucideIcons.tag,
            label: priceLabel,
            showChevron: true,
            onTap: onPriceTap,
          ),
        ],
      ),
    );
  }
}

class _OutlineChip extends StatelessWidget {
  const _OutlineChip({
    required this.icon,
    required this.label,
    required this.onTap,
    this.showChevron = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool showChevron;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(r.radiusXl),
        child: Ink(
          padding: EdgeInsets.symmetric(
            horizontal: r.rw(12),
            vertical: r.rh(8),
          ),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(r.radiusXl),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: r.iconSm, color: AppColors.textSecondary),
              HGapPx(r.rw(6)),
              Text(
                label,
                style: GoogleFonts.figtree(
                  fontSize: r.sp(12),
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
              if (showChevron) ...[
                HGapPx(r.rw(2)),
                Icon(
                  LucideIcons.chevronDown,
                  size: r.iconSm,
                  color: AppColors.textMuted,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class EventsSectionTitle extends StatelessWidget {
  const EventsSectionTitle({super.key});

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Padding(
      padding: r.screenPadding.copyWith(top: r.rh(18), bottom: r.rh(10)),
      child: Text(
        'Upcoming Events',
        style: GoogleFonts.figtree(
          fontSize: r.sp(17),
          fontWeight: FontWeight.w800,
          color: AppColors.textPrimary,
        ),
      ),
    );
  }
}

class EventDiscoveryCard extends StatelessWidget {
  const EventDiscoveryCard({
    super.key,
    required this.event,
    required this.distanceLabel,
    required this.saved,
    required this.onTap,
    required this.onSaveToggle,
  });

  final LocalEvent event;
  final String distanceLabel;
  final bool saved;
  final VoidCallback onTap;
  final VoidCallback onSaveToggle;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final badge = eventBadge(event);
    final dateText = formatEventDateTime(event.startsAt.toLocal());
    final locationLine =
        '${event.venueName}${distanceLabel.isNotEmpty ? ' · $distanceLabel' : ''}';

    return Padding(
      padding: r.screenPadding.copyWith(top: 0, bottom: r.rh(10)),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(r.radiusLg),
          child: Ink(
            padding: EdgeInsets.all(r.rw(12)),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(r.radiusLg),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                HomeCardImage(
                  width: r.rw(72),
                  height: r.rw(72),
                  imageColor: AppColors.categoryFunBg,
                  placeholderIcon: LucideIcons.ticket,
                  imageUrl: event.imageUrl,
                  borderRadius: BorderRadius.circular(r.radiusMd),
                ),
                HGapPx(r.rw(12)),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              event.title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.figtree(
                                fontSize: r.sp(14),
                                fontWeight: FontWeight.w800,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ),
                          const HGapPx(6),
                          _StatusBadge(label: badge.label, tone: badge.tone),
                        ],
                      ),
                      VGapPx(r.rh(4)),
                      Text(
                        event.venueName,
                        style: GoogleFonts.figtree(
                          fontSize: r.sp(12),
                          color: AppColors.textMuted,
                        ),
                      ),
                      VGapPx(r.rh(8)),
                      _MetaRow(icon: LucideIcons.calendar, text: dateText),
                      VGapPx(r.rh(4)),
                      _MetaRow(icon: LucideIcons.mapPin, text: locationLine),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: onSaveToggle,
                  icon: Icon(
                    saved ? LucideIcons.heart : LucideIcons.heart,
                    fill: saved ? 1.0 : 0.0,
                    color: saved ? AppColors.categoryFun : AppColors.textMuted,
                    size: r.iconSm,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.label, required this.tone});

  final String label;
  final String tone;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final (bg, fg) = switch (tone) {
      'success' => (AppColors.successBg, AppColors.success),
      'warning' => (AppColors.warningBg, AppColors.warning),
      'muted' => (
        AppColors.border.withValues(alpha: 0.35),
        AppColors.textMuted,
      ),
      _ => (AppColors.categoryFunBg, AppColors.categoryFun),
    };

    return Container(
      padding: EdgeInsets.symmetric(horizontal: r.rw(8), vertical: r.rh(3)),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(r.radiusSm),
      ),
      child: Text(
        label,
        style: GoogleFonts.figtree(
          fontSize: r.sp(10),
          fontWeight: FontWeight.w700,
          color: fg,
        ),
      ),
    );
  }
}

class _MetaRow extends StatelessWidget {
  const _MetaRow({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Row(
      children: [
        Icon(icon, size: r.iconSm, color: AppColors.textMuted),
        HGapPx(r.rw(6)),
        Expanded(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.figtree(
              fontSize: r.sp(11),
              color: AppColors.textSecondary,
            ),
          ),
        ),
      ],
    );
  }
}
