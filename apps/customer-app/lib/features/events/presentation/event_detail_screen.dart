import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/config/app_config.dart';
import '../../../core/payments/razorpay_checkout.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import '../../../core/widgets/app_back_button.dart';
import '../../../core/widgets/skeleton.dart';
import '../../onboarding/application/onboarding_provider.dart';
import '../../profile/application/profile_provider.dart';
import '../application/events_provider.dart';
import '../data/events_repository.dart';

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
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Ticket ${session.ticket.ticketCode} confirmed'),
        ),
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
    return ListView(
      padding: EdgeInsets.all(r.rw(16)),
      children: [
        Text(
          event.title,
          style: GoogleFonts.figtree(
            fontSize: r.sp(22),
            fontWeight: FontWeight.w800,
          ),
        ),
        VGapPx(8),
        Text(
          event.statusLabel,
          style: GoogleFonts.figtree(
            fontSize: r.sp(12),
            fontWeight: FontWeight.w700,
            color: AppColors.homeNavActive,
          ),
        ),
        VGapPx(8),
        Text(
          event.venueName,
          style: GoogleFonts.figtree(
            fontSize: r.sp(14),
            color: AppColors.textSecondary,
          ),
        ),
        if (event.address != null && event.address!.isNotEmpty) ...[
          VGapPx(4),
          Text(
            event.address!,
            style: GoogleFonts.figtree(
              fontSize: r.sp(13),
              color: AppColors.textMuted,
            ),
          ),
        ],
        VGapPx(8),
        Text(
          event.startsAt.toLocal().toString(),
          style: GoogleFonts.figtree(
            fontSize: r.sp(13),
            fontWeight: FontWeight.w600,
          ),
        ),
        if (event.description != null && event.description!.isNotEmpty) ...[
          VGapPx(16),
          Text(
            event.description!,
            style: GoogleFonts.figtree(
              fontSize: r.sp(14),
              color: AppColors.textSecondary,
            ),
          ),
        ],
        VGapPx(20),
        Text(
          '${event.priceLabel} per ticket',
          style: GoogleFonts.figtree(
            fontSize: r.sp(16),
            fontWeight: FontWeight.w800,
          ),
        ),
        VGapPx(12),
        Row(
          children: [
            IconButton(
              onPressed: _quantity > 1
                  ? () => setState(() => _quantity--)
                  : null,
              icon: const Icon(Icons.remove_circle_outline),
            ),
            Text(
              '$_quantity',
              style: GoogleFonts.figtree(fontWeight: FontWeight.w700),
            ),
            IconButton(
              onPressed: _quantity < 10
                  ? () => setState(() => _quantity++)
                  : null,
              icon: const Icon(Icons.add_circle_outline),
            ),
            const Spacer(),
            FilledButton(
              onPressed: _buying ? null : _buy,
              child: Text(_buying ? 'Buying…' : 'Buy tickets'),
            ),
          ],
        ),
      ],
    );
  }
}
