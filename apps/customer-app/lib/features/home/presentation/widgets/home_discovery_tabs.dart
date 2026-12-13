import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/routing/routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_responsive.dart';
import '../../../../core/theme/app_text.dart';
import '../../../../core/widgets/app_chips.dart';
import '../../../../core/widgets/app_loader.dart';
import '../../../../core/widgets/fill_remaining.dart';
import '../../../discovery/application/discovery_provider.dart';
import '../../../discovery/application/discovery_radius.dart';
import '../../../discovery/data/discovery_models.dart';
import '../../../discovery/data/vendor_ui_mapper.dart';
import '../../../events/application/events_provider.dart';
import '../../../events/application/saved_events_provider.dart';
import '../../../events/presentation/events_filters.dart';
import '../../../events/presentation/widgets/events_discovery_widgets.dart';
import '../../../profile/application/profile_provider.dart';
import '../../../profile/presentation/profile_screens.dart';
import '../../../profile/presentation/widgets/profile_widgets.dart';
import '../../../search/application/explore_products_provider.dart';
import '../../../shops/presentation/shop_navigation.dart';
import 'home_card_image.dart';
import 'home_feed_sections.dart';

/// The best rated shops and services around, with their products.
class TopRatedTab extends ConsumerStatefulWidget {
  const TopRatedTab({super.key});

  @override
  ConsumerState<TopRatedTab> createState() => _TopRatedTabState();
}

class _TopRatedTabState extends ConsumerState<TopRatedTab> {
  String? _category;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final isPremium = ref.watch(isPremiumProvider);
    final radius = clientDiscoveryRadius(
      isPremium: isPremium,
      premiumRadiusMeters: ref.watch(premiumRadiusMetersProvider),
    );
    final result = ref.watch(
      discoveryResultProvider(
        DiscoveryQueryParams(
          radiusMeters: radius,
          category: _category,
          sortBy: 'topRated',
        ),
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _CategoryChips(
          selected: _category,
          onSelected: (value) => setState(() => _category = value),
        ),
        if (!isPremium)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: () => context.push(AppRoutes.profilePremium),
              icon: Icon(LucideIcons.lock, size: r.rw(14)),
              label: Text(
                'Within ${radius ~/ 1000} km · Go Pro to search wider',
              ),
              style: TextButton.styleFrom(
                foregroundColor: AppColors.brandOrange,
                padding: r.screenPadding.copyWith(top: 0, bottom: 0),
                textStyle: AppText.caption(context),
              ),
            ),
          ),
        _Loaded(
          result: result,
          builder: (data) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _Products(vendors: data.vendors, title: 'Popular products'),
              if (data.vendors.isNotEmpty)
                const _Title('Top rated shops & services'),
              for (final vendor in data.vendors.take(20))
                _VendorRow(vendor: vendor),
              if (data.vendors.isEmpty)
                _category == null
                    ? const _Empty(
                        'No top rated places yet',
                        'Rated shops and services near you will show up here.',
                      )
                    : _Empty(
                        'Nothing in this category',
                        'Pick another one, or look at everything nearby.',
                        actionLabel: 'Show all',
                        onAction: () => setState(() => _category = null),
                      ),
            ],
          ),
        ),
      ],
    );
  }
}

enum _Saved { all, shops, products, events }

/// Everything the user hearted, in one place.
class FavouritesTab extends ConsumerStatefulWidget {
  const FavouritesTab({super.key, this.showProducts = false});

  /// Open on the Products chip.
  final bool showProducts;

  @override
  ConsumerState<FavouritesTab> createState() => _FavouritesTabState();
}

class _FavouritesTabState extends ConsumerState<FavouritesTab> {
  late _Saved _kind = widget.showProducts ? _Saved.products : _Saved.all;

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(profileProvider);
    final eventCount = ref.watch(savedEventsProvider).length;
    String label(String name, int count) =>
        count == 0 ? name : '$name ($count)';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppChips<_Saved>(
          items: [
            (_Saved.all, 'All'),
            (_Saved.shops, label('Shops', profile.favorites.length)),
            (_Saved.products, label('Products', profile.wishlist.length)),
            (_Saved.events, label('Events', eventCount)),
          ],
          selected: _kind,
          onSelected: (value) => setState(() => _kind = value),
        ),
        VGapPx(8),
        switch (_kind) {
          _Saved.all => _everything(
            context,
            shops: profile.favorites.isNotEmpty,
            products: profile.wishlist.isNotEmpty,
            events: eventCount > 0,
          ),
          _Saved.shops => const SavedList(embedded: true),
          _Saved.products => const SavedList(embedded: true, products: true),
          _Saved.events => const _SavedEvents(),
        },
      ],
    );
  }

  Widget _everything(
    BuildContext context, {
    required bool shops,
    required bool products,
    required bool events,
  }) {
    if (!shops && !products && !events) {
      return FillRemaining(
        child: ProfileEmptyState(
          title: 'Nothing saved yet',
          subtitle: "Tap the heart on a shop, product or event and it's here.",
          icon: LucideIcons.heart,
          actionLabel: 'Explore nearby',
          onAction: () => context.push(AppRoutes.shopsNearYou),
        ),
      );
    }
    final r = context.r;
    Widget heading(String text) => Padding(
      // Same side inset as the saved lists below.
      padding: EdgeInsets.fromLTRB(r.rw(16), r.rw(8), r.rw(16), 0),
      child: Text(text, style: AppText.title(context)),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (shops) ...[heading('Shops'), const SavedList(embedded: true)],
        if (products) ...[
          heading('Products'),
          const SavedList(embedded: true, products: true),
        ],
        if (events) ...[heading('Events'), const _SavedEvents()],
      ],
    );
  }
}

class _SavedEvents extends ConsumerWidget {
  const _SavedEvents();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final saved = ref.watch(savedEventsProvider);
    final events = [
      for (final event
          in ref.watch(localEventsProvider).asData?.value ?? const [])
        if (saved.contains(event.id) && isUpcomingEvent(event)) event,
    ];
    if (events.isEmpty) {
      return const _Empty(
        'No saved events',
        'Heart an event under Fun to keep it here.',
      );
    }
    return Column(
      children: [
        for (final event in events)
          EventDiscoveryCard(
            event: event,
            distanceLabel: '',
            saved: true,
            onTap: () =>
                context.push(AppRoutes.eventDetailPath(event.id), extra: event),
            onSaveToggle: () =>
                ref.read(savedEventsProvider.notifier).toggle(event.id),
          ),
      ],
    );
  }
}

/// Chips for the live categories.
class _CategoryChips extends ConsumerWidget {
  const _CategoryChips({required this.selected, required this.onSelected});

  final String? selected;
  final ValueChanged<String?> onSelected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final categories =
        ref.watch(discoveryCategoriesProvider(null)).asData?.value ?? const [];
    return AppChips<String?>(
      items: [
        (null, 'All'),
        for (final category in categories) (category.slug, category.name),
      ],
      selected: selected,
      onSelected: onSelected,
    );
  }
}

class _Loaded extends StatelessWidget {
  const _Loaded({required this.result, required this.builder});

  final AsyncValue<DiscoveryResult> result;
  final Widget Function(DiscoveryResult) builder;

  @override
  Widget build(BuildContext context) => result.when(
    skipLoadingOnReload: true,
    loading: () => Padding(
      padding: EdgeInsets.only(top: context.r.rw(40)),
      child: const AppLoader(),
    ),
    error: (_, _) => const _Empty('Could not load', 'Pull down to try again.'),
    data: builder,
  );
}

class _Title extends StatelessWidget {
  const _Title(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    return Padding(
      padding: r.screenPadding.copyWith(top: r.rw(16), bottom: r.rw(10)),
      child: Text(text, style: AppText.headline(context)),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty(this.title, this.subtitle, {this.actionLabel, this.onAction});

  final String title;
  final String subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => FillRemaining(
    child: ProfileEmptyState(
      title: title,
      subtitle: subtitle,
      icon: LucideIcons.searchX,
      actionLabel: actionLabel,
      onAction: onAction,
    ),
  );
}

class _Products extends ConsumerWidget {
  const _Products({required this.vendors, required this.title});

  final List<DiscoveryVendor> vendors;
  final String title;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final r = context.r;
    final hits = watchExploreProducts(ref, vendors);
    if (hits.isEmpty) return const SizedBox.shrink();
    final shown = hits.take(6).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Title(title),
        Padding(
          padding: r.screenPadding.copyWith(top: 0, bottom: 0),
          child: LayoutBuilder(
            builder: (context, box) {
              final gap = r.rw(10);
              final width = (box.maxWidth - gap * 2) / 3;
              return Wrap(
                spacing: gap,
                runSpacing: r.rw(14),
                children: [
                  for (final hit in shown)
                    SizedBox(
                      width: width,
                      child: Consumer(
                        builder: (context, ref, _) => buildHomeFeedProductCard(
                          context,
                          ref,
                          VendorUiMapper.toHomeProduct(hit.product),
                          hit.vendor,
                          tileWidth: width,
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}

class _VendorRow extends StatelessWidget {
  const _VendorRow({required this.vendor});

  final DiscoveryVendor vendor;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final shop = VendorUiMapper.toShopItem(vendor);
    final radius = BorderRadius.circular(r.radiusLg);

    return Padding(
      padding: r.screenPadding.copyWith(top: 0, bottom: r.rw(10)),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => openShopDetail(context, vendor.id),
          borderRadius: radius,
          child: Ink(
            padding: EdgeInsets.all(r.rw(12)),
            decoration: BoxDecoration(
              borderRadius: radius,
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              children: [
                HomeCardImage(
                  width: r.rw(56),
                  height: r.rw(56),
                  imageColor: shop.imageColor,
                  placeholderIcon: shop.placeholderIcon,
                  imageUrl: shop.imageUrl,
                  borderRadius: BorderRadius.circular(r.radiusMd),
                ),
                HGapPx(12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        vendor.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.title(context),
                      ),
                      VGapPx(2),
                      Text(
                        [
                          ?vendor.category,
                          if (vendor.rating > 0) '${vendor.rating}★',
                          ?vendor.distance,
                        ].join(' · '),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.caption(context),
                      ),
                      VGapPx(2),
                      Text(
                        vendor.isOpen ? 'Open now' : 'Closed',
                        style: AppText.caption(
                          context,
                          color: vendor.isOpen
                              ? AppColors.success
                              : AppColors.textMuted,
                        ),
                      ),
                    ],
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
