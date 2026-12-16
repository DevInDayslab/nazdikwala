import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/config/app_config.dart';
import '../../../core/payments/razorpay_checkout.dart';
import '../../../core/routing/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/utils/maps_launcher.dart';
import '../../../core/widgets/app_back_button.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/widgets/skeleton.dart';
import '../../home/presentation/widgets/home_card_image.dart';
import '../../onboarding/application/onboarding_provider.dart';
import '../../profile/application/profile_provider.dart';
import '../../profile/presentation/widgets/profile_widgets.dart';
import '../application/events_provider.dart';
import '../data/events_repository.dart';
import 'events_filters.dart';

class EventDetailScreen extends ConsumerWidget {
  const EventDetailScreen({super.key, required this.eventId, this.initial});

  final String eventId;
  final LocalEvent? initial;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final r = context.r;
    final detailAsync = ref.watch(localEventDetailProvider(eventId));

    return Scaffold(
      backgroundColor: AppColors.homeBg,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(r.rw(8), r.rh(8), r.rw(16), 0),
              child: Row(
                children: [
                  const AppBackButton(),
                  HGapPx(8),
                  Expanded(
                    child: Text(
                      'Event',
                      style: GoogleFonts.figtree(
                        fontSize: r.sp(18),
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: detailAsync.when(
                skipLoadingOnReload: true,
                loading: () => initial == null
                    ? const SkeletonListBody()
                    : _EventDetailBody(event: initial!),
                error: (error, _) => initial != null
                    ? _EventDetailBody(event: initial!)
                    : Center(child: Text(error.toString())),
                data: (event) => _EventDetailBody(event: event),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EventDetailBody extends ConsumerStatefulWidget {
  const _EventDetailBody({required this.event});

  final LocalEvent event;

  @override
  ConsumerState<_EventDetailBody> createState() => _EventDetailBodyState();
}

class _EventDetailBodyState extends ConsumerState<_EventDetailBody> {
  int _quantity = 1;
  bool _buying = false;

  LocalEvent get event => widget.event;

  Future<void> _buy() async {
    if (!AppConfig.useApi) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Connect the API to buy tickets')),
      );
      return;
    }
    setState(() => _buying = true);
    try {
      final repo = ref.read(eventsRepositoryProvider);
      final session = await repo.purchaseTickets(event.id, quantity: _quantity);
      if (!session.captured &&
          session.razorpayOrderId != null &&
          session.razorpayOrderId!.isNotEmpty) {
        final profile = ref.read(profileProvider);
        final onboarding = ref.read(onboardingProvider);
        final paid = await RazorpayCheckout().open(
          keyId: session.keyId,
          amountMinor: session.amountMinor,
          orderId: session.razorpayOrderId,
          name: event.title,
          contact: profile.phone.isNotEmpty
              ? profile.phone
              : onboarding.phoneNumber,
          email: profile.email,
          customerName: profile.name.isNotEmpty
              ? profile.name
              : onboarding.fullName,
        );
        await repo.verifyPurchase(
          razorpayOrderId: paid.orderId,
          razorpayPaymentId: paid.paymentId,
          razorpaySignature: paid.signature,
        );
      }
      if (!mounted) return;
      context.push(
        AppRoutes.ticketDetailPath(session.ticket.id),
        extra: session.ticket,
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.toString().replaceFirst('Exception: ', '')),
        ),
      );
    } finally {
      if (mounted) setState(() => _buying = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final start = event.startsAt.toLocal();
    final description = event.description?.trim() ?? '';
    final address = event.address?.trim() ?? '';
    final total = '₹${(event.unitPriceMinor * _quantity / 100).round()}';
    final bookable = event.status == null || event.status == 'PUBLISHED';

    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: EdgeInsets.all(r.rw(16)),
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(r.radiusXl),
                child: AspectRatio(
                  aspectRatio: 16 / 9,
                  child: _EventCover(imageUrl: event.imageUrl),
                ),
              ),
              VGapPx(16),
              Text(event.title, style: AppText.display(context)),
              VGapPx(6),
              Text(
                event.statusLabel,
                style: AppText.label(context, color: AppColors.brandOrange),
              ),
              VGapPx(16),
              ProfileCard(
                padding: EdgeInsets.symmetric(vertical: r.rw(6)),
                child: Column(
                  children: [
                    _InfoRow(
                      icon: LucideIcons.calendarDays,
                      title: formatEventDateTime(start),
                      subtitle: '${start.year}',
                    ),
                    const Divider(height: 1, color: AppColors.navySoft),
                    _InfoRow(
                      icon: LucideIcons.mapPin,
                      title: event.venueName,
                      subtitle: address.isEmpty ? event.city : address,
                      trailing: LucideIcons.navigation,
                      onTap: () => launchMapsDirections(
                        latitude: event.latitude,
                        longitude: event.longitude,
                        query: mapsLocationQuery(
                          name: event.venueName,
                          address: event.address,
                          locality: event.city,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (description.isNotEmpty) ...[
                VGapPx(20),
                Text('About', style: AppText.headline(context)),
                VGapPx(6),
                Text(
                  description,
                  style: AppText.body(context, color: AppColors.textSecondary),
                ),
              ],
            ],
          ),
        ),
        if (bookable)
          Container(
            padding: EdgeInsets.fromLTRB(
              r.rw(16),
              r.rw(10),
              r.rw(16),
              r.rw(10),
            ),
            decoration: const BoxDecoration(
              color: AppColors.surface,
              border: Border(top: BorderSide(color: AppColors.navySoft)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(total, style: AppText.headline(context)),
                          Text(
                            '${event.priceLabel} per ticket',
                            style: AppText.caption(context),
                          ),
                        ],
                      ),
                    ),
                    _QuantityStepper(
                      quantity: _quantity,
                      onChanged: (value) => setState(() => _quantity = value),
                    ),
                  ],
                ),
                VGapPx(10),
                PrimaryButton(
                  label: _quantity == 1
                      ? 'Book 1 ticket'
                      : 'Book $_quantity tickets',
                  pill: true,
                  isLoading: _buying,
                  onPressed: _buy,
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _EventCover extends StatelessWidget {
  const _EventCover({this.imageUrl});

  final String? imageUrl;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => HomeCardImage(
        width: constraints.maxWidth,
        height: constraints.maxHeight,
        imageColor: AppColors.navySoft,
        placeholderIcon: LucideIcons.ticket,
        imageUrl: imageUrl,
        borderRadius: BorderRadius.zero,
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.title,
    this.subtitle,
    this.trailing,
    this.onTap,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final IconData? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: r.rw(14), vertical: r.rw(10)),
        child: Row(
          children: [
            Icon(icon, size: r.sp(20), color: AppColors.navy),
            HGapPx(14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: AppText.title(context)),
                  if (subtitle != null && subtitle!.isNotEmpty)
                    Text(subtitle!, style: AppText.caption(context)),
                ],
              ),
            ),
            if (trailing != null)
              Icon(trailing, size: r.sp(18), color: AppColors.brandOrange),
          ],
        ),
      ),
    );
  }
}

class _QuantityStepper extends StatelessWidget {
  const _QuantityStepper({required this.quantity, required this.onChanged});

  final int quantity;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.navySoft,
        borderRadius: BorderRadius.circular(r.rw(30)),
      ),
      child: Row(
        children: [
          IconButton(
            tooltip: 'Fewer tickets',
            onPressed: quantity > 1 ? () => onChanged(quantity - 1) : null,
            icon: Icon(LucideIcons.minus, size: r.sp(18)),
          ),
          SizedBox(
            width: r.rw(24),
            child: Text(
              '$quantity',
              textAlign: TextAlign.center,
              style: AppText.title(context),
            ),
          ),
          IconButton(
            tooltip: 'More tickets',
            onPressed: quantity < 10 ? () => onChanged(quantity + 1) : null,
            icon: Icon(LucideIcons.plus, size: r.sp(18)),
          ),
        ],
      ),
    );
  }
}
