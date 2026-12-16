import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/location/location_provider.dart';
import '../../../core/theme/app_responsive.dart';
import '../../../core/utils/phone_launcher.dart';
import '../../../core/widgets/skeleton.dart';
import '../../home/presentation/widgets/home_search_bar.dart';
import '../../profile/presentation/widgets/profile_widgets.dart';
import '../../discovery/data/discovery_models.dart';
import '../application/urban_services_provider.dart';
import '../data/services_models.dart';
import 'service_detail_screen.dart';
import 'widgets/services_widgets.dart';

const _all = ServiceCategory(
  id: '',
  label: 'All',
  icon: LucideIcons.layoutGrid,
);

/// Every provider nearby, filtered by the pills. Tapping one opens booking.
class UrbanServicesScreen extends ConsumerStatefulWidget {
  const UrbanServicesScreen({super.key});

  @override
  ConsumerState<UrbanServicesScreen> createState() =>
      _UrbanServicesScreenState();
}

class _UrbanServicesScreenState extends ConsumerState<UrbanServicesScreen> {
  String _categoryId = _all.id;
  final _search = TextEditingController();
  Timer? _debounce;
  String _query = '';

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  void _onSearchChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), () {
      if (mounted) setState(() => _query = value.trim());
    });
  }

  /// Names and trades match at once from the loaded list; offered jobs come
  /// from the server.
  List<DiscoveryVendor> _matching(
    List<DiscoveryVendor> loaded,
    List<DiscoveryVendor> found,
  ) {
    final needle = _query.toLowerCase();
    bool has(String? text) => text?.toLowerCase().contains(needle) ?? false;
    final local = loaded.where((v) => has(v.name) || has(v.category)).toList();
    final ids = local.map((v) => v.id).toSet();
    return [...local, ...found.where((v) => !ids.contains(v.id))];
  }

  @override
  void initState() {
    super.initState();
    Future.microtask(() => ref.read(geoLocationProvider.future));
  }

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final categories = ref.watch(urbanServiceCategoriesProvider);
    final query = _categoryId.isEmpty ? null : _categoryId;
    var vendors = ref.watch(urbanServiceVendorsProvider(query));
    if (_query.isNotEmpty && vendors.hasValue) {
      final found = ref.watch(
        urbanServiceSearchProvider((category: query, query: _query)),
      );
      final matches = _matching(vendors.requireValue, found.value ?? const []);
      vendors = matches.isEmpty && found.isLoading
          ? const AsyncLoading()
          : AsyncData(matches);
    }

    return ProfileSubScreenScaffold(
      title: 'Urban Services',
      child: Column(
        children: [
          VGapPx(4),
          HomeSearchBar(
            key: const Key('services_search'),
            controller: _search,
            hint: 'Search a job, e.g. AC repair',
            sideInset: r.screenPadding.left,
            showMic: false,
            showCamera: false,
            onChanged: _onSearchChanged,
          ),
          VGapPx(10),
          categories.when(
            skipLoadingOnReload: true,
            loading: () => Padding(
              padding: EdgeInsets.symmetric(horizontal: r.rw(16)),
              child: const SkeletonPulse(
                child: SkeletonBar(height: 36, radius: 18),
              ),
            ),
            error: (_, _) => _chips(const []),
            data: _chips,
          ),
          VGapPx(12),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () =>
                  ref.refresh(urbanServiceVendorsProvider(query).future),
              child: vendors.when(
                skipLoadingOnReload: true,
                loading: () =>
                    const SingleChildScrollView(child: SkeletonListBody()),
                error: (_, _) => _message(
                  ProfileEmptyState(
                    title: 'Could not load service providers',
                    subtitle: 'Check your connection and try again.',
                    icon: LucideIcons.wifiOff,
                    actionLabel: 'Retry',
                    onAction: () =>
                        ref.invalidate(urbanServiceVendorsProvider(query)),
                  ),
                ),
                data: (list) => list.isEmpty
                    ? _message(
                        ProfileEmptyState(
                          title: _query.isEmpty
                              ? 'No providers nearby yet'
                              : 'No matches for "$_query"',
                          subtitle: _query.isEmpty
                              ? 'Try another category, or check back soon.'
                              : 'Try another job or category.',
                          icon: LucideIcons.wrench,
                        ),
                      )
                    : ListView.separated(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: EdgeInsets.only(
                          top: r.rh(4),
                          bottom:
                              MediaQuery.paddingOf(context).bottom + r.rh(16),
                        ),
                        itemCount: list.length,
                        separatorBuilder: (_, _) => VGapPx(10),
                        itemBuilder: (context, i) => ServiceProviderCard(
                          provider: ServicesUiMapper.toServiceProvider(list[i]),
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) =>
                                  ServiceDetailScreen(vendor: list[i]),
                            ),
                          ),
                          onCall: () => launchPhoneCall(
                            list[i].phone,
                            onError: (message) => ScaffoldMessenger.of(
                              context,
                            ).showSnackBar(SnackBar(content: Text(message))),
                          ),
                        ),
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _chips(List<ServiceCategory> categories) => ServiceCategoryChips(
    categories: [_all, ...categories],
    selectedId: _categoryId,
    onSelected: (id) => setState(() => _categoryId = id),
  );

  /// Scrollable, so pull to refresh still works with nothing to list.
  Widget _message(Widget child) => ListView(
    physics: const AlwaysScrollableScrollPhysics(),
    children: [VGapPx(48), child],
  );
}
