import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:geolocator/geolocator.dart';

import '../../../core/location/geo_distance.dart';
import '../../../core/location/location_provider.dart';
import '../../../core/routing/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import '../../../core/widgets/skeleton.dart';
import '../../home/presentation/home_address.dart';
import '../../home/presentation/location_picker_sheet.dart';
import '../../onboarding/application/onboarding_provider.dart';
import '../application/events_provider.dart';
import '../application/saved_events_provider.dart';
import '../data/events_repository.dart';
import '../../profile/presentation/premium_gate.dart';
import 'events_filters.dart';
import 'widgets/events_discovery_widgets.dart';

class EventsScreen extends ConsumerStatefulWidget {
  const EventsScreen({super.key});

  @override
  ConsumerState<EventsScreen> createState() => _EventsScreenState();
}

class _EventsScreenState extends ConsumerState<EventsScreen> {
  final _listKey = GlobalKey();
  final _scrollController = ScrollController();
  EventDiscoveryCategory _category = EventDiscoveryCategory.all;
  EventsDateFilter _dateFilter = EventsDateFilter.any;
  EventsPriceFilter _priceFilter = EventsPriceFilter.any;
  int _radiusKm = 5;

  @override
  void initState() {
    super.initState();
    Future.microtask(() => ref.read(geoLocationProvider.future));
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToEvents() {
    final ctx = _listKey.currentContext;
    if (ctx != null) {
      Scrollable.ensureVisible(
        ctx,
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeOutCubic,
      );
      return;
    }
    _scrollController.animateTo(
      _scrollController.position.maxScrollExtent * 0.45,
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeOutCubic,
    );
  }

  List<LocalEvent> _filterEvents(List<LocalEvent> events) {
    final coords = ref.read(currentCoordinatesProvider);
    return events.where((event) {
      if (!isUpcomingEvent(event)) return false;
      if (!matchesEventCategory(event, _category)) return false;
      if (!matchesDateFilter(event, _dateFilter)) return false;
      if (!matchesPriceFilter(event, _priceFilter)) return false;
      final lat = event.latitude;
      final lng = event.longitude;
      if (lat != null && lng != null) {
        final meters = Geolocator.distanceBetween(
          coords.latitude,
          coords.longitude,
          lat,
          lng,
        );
        if (meters > _radiusKm * 1000) return false;
      }
      return true;
    }).toList()..sort((a, b) => a.startsAt.compareTo(b.startsAt));
  }

  String _distanceLabel(LocalEvent event) {
    final lat = event.latitude;
    final lng = event.longitude;
    if (lat == null || lng == null) {
      return event.city ?? '';
    }
    final coords = ref.watch(currentCoordinatesProvider);
    return distanceLabelBetween(
      originLatitude: coords.latitude,
      originLongitude: coords.longitude,
      destinationLatitude: lat,
      destinationLongitude: lng,
    );
  }

  Future<void> _pickOptionSheet({
    required String title,
    required List<(String, VoidCallback)> options,
  }) {
    final r = context.r;
    return showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(r.radiusXl)),
      ),
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(r.rw(16), r.rh(12), r.rw(16), r.rh(8)),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: r.sp(16),
                    fontWeight: FontWeight.w800,
                  ),
                ),
                VGapPx(12),
                for (final option in options)
                  ListTile(
                    title: Text(option.$1),
                    onTap: () {
                      Navigator.pop(context);
                      option.$2();
                    },
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  String get _dateFilterLabel => switch (_dateFilter) {
    EventsDateFilter.any => 'Any Date',
    EventsDateFilter.today => 'Today',
    EventsDateFilter.thisWeek => 'This Week',
  };

  String get _priceFilterLabel => switch (_priceFilter) {
    EventsPriceFilter.any => 'Price',
    EventsPriceFilter.free => 'Free',
    EventsPriceFilter.under500 => 'Under ₹500',
    EventsPriceFilter.paid => 'Paid',
  };

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final eventsAsync = ref.watch(localEventsProvider);
    final onboarding = ref.watch(onboardingProvider);
    final savedIds = ref.watch(savedEventsProvider);
    final filtersActive =
        _category != EventDiscoveryCategory.all ||
        _dateFilter != EventsDateFilter.any ||
        _priceFilter != EventsPriceFilter.any ||
        _radiusKm != 5;

    return Scaffold(
      backgroundColor: AppColors.homeBg,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            EventsDiscoveryHeader(
              locationLabel: homeLocationName(onboarding),
              onLocationTap: () => showLocationPickerSheet(context),
            ),
            Expanded(
              child: eventsAsync.when(
                skipLoadingOnReload: true,
                loading: () => const SkeletonListBody(),
                error: (error, _) => Center(child: Text(error.toString())),
                data: (events) {
                  final filtered = _filterEvents(events);
                  return RefreshIndicator(
                    color: AppColors.homeNavActive,
                    onRefresh: () => ref.refresh(localEventsProvider.future),
                    child: CustomScrollView(
                      controller: _scrollController,
                      physics: const AlwaysScrollableScrollPhysics(
                        parent: BouncingScrollPhysics(),
                      ),
                      slivers: [
                        SliverToBoxAdapter(
                          child: EventsHeroCard(onExplore: _scrollToEvents),
                        ),
                        SliverToBoxAdapter(
                          child: EventsCategoryCarousel(
                            available: {
                              for (final event in events.where(isUpcomingEvent))
                                ?inferEventCategoryId(event),
                            },
                            selected: _category,
                            onSelected: (value) =>
                                setState(() => _category = value),
                          ),
                        ),
                        SliverToBoxAdapter(
                          child: EventsFilterBar(
                            onClear: filtersActive
                                ? () => setState(() {
                                    _category = EventDiscoveryCategory.all;
                                    _dateFilter = EventsDateFilter.any;
                                    _priceFilter = EventsPriceFilter.any;
                                    _radiusKm = 5;
                                  })
                                : null,
                            distanceLabel: 'Within $_radiusKm km',
                            dateLabel: _dateFilterLabel,
                            priceLabel: _priceFilterLabel,
                            onDistanceTap: () => _pickOptionSheet(
                              title: 'Distance',
                              options: [
                                for (final km in [2, 5, 10, 25])
                                  (
                                    'Within $km km',
                                    () => setState(() => _radiusKm = km),
                                  ),
                              ],
                            ),
                            onDateTap: () => _pickOptionSheet(
                              title: 'Date',
                              options: [
                                (
                                  'Any Date',
                                  () => setState(
                                    () => _dateFilter = EventsDateFilter.any,
                                  ),
                                ),
                                (
                                  'Today',
                                  () => setState(
                                    () => _dateFilter = EventsDateFilter.today,
                                  ),
                                ),
                                (
                                  'This Week',
                                  () => setState(
                                    () =>
                                        _dateFilter = EventsDateFilter.thisWeek,
                                  ),
                                ),
                              ],
                            ),
                            onPriceTap: () => _pickOptionSheet(
                              title: 'Price',
                              options: [
                                (
                                  'Any',
                                  () => setState(
                                    () => _priceFilter = EventsPriceFilter.any,
                                  ),
                                ),
                                (
                                  'Free',
                                  () => setState(
                                    () => _priceFilter = EventsPriceFilter.free,
                                  ),
                                ),
                                (
                                  'Under ₹500',
                                  () => setState(
                                    () => _priceFilter =
                                        EventsPriceFilter.under500,
                                  ),
                                ),
                                (
                                  'Paid',
                                  () => setState(
                                    () => _priceFilter = EventsPriceFilter.paid,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        SliverToBoxAdapter(
                          key: _listKey,
                          child: const EventsSectionTitle(),
                        ),
                        if (filtered.isEmpty)
                          SliverFillRemaining(
                            hasScrollBody: false,
                            child: Center(
                              child: Padding(
                                padding: r.screenPadding,
                                child: Text(
                                  'No events match your filters. Try widening distance or date.',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: AppColors.textMuted,
                                    fontSize: r.sp(14),
                                  ),
                                ),
                              ),
                            ),
                          )
                        else
                          SliverList(
                            delegate: SliverChildBuilderDelegate((
                              context,
                              index,
                            ) {
                              final event = filtered[index];
                              return EventDiscoveryCard(
                                event: event,
                                distanceLabel: _distanceLabel(event),
                                saved: savedIds.contains(event.id),
                                onTap: () => context.push(
                                  AppRoutes.eventDetailPath(event.id),
                                  extra: event,
                                ),
                                onSaveToggle: () {
                                  if (!savedIds.contains(event.id) &&
                                      !allowSave(
                                        context,
                                        ref,
                                        SaveKind.event,
                                      )) {
                                    return;
                                  }
                                  ref
                                      .read(savedEventsProvider.notifier)
                                      .toggle(event.id);
                                },
                              );
                            }, childCount: filtered.length),
                          ),
                        SliverToBoxAdapter(child: VGapPx(24)),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
