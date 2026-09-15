import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/api_client.dart';
import '../../../../core/theme/app_responsive.dart';
import '../../../onboarding/application/onboarding_provider.dart';
import '../../../profile/application/profile_provider.dart';
import '../../application/checkout_order_repository_provider.dart';
import '../../data/checkout_razorpay_payment.dart';
import 'checkout_confirmation_widgets.dart';

class CheckoutRazorpayPaySection extends ConsumerStatefulWidget {
  const CheckoutRazorpayPaySection({
    super.key,
    required this.orderId,
    this.onPaid,
    this.showSectionTitle = true,
  });

  final String orderId;
  final VoidCallback? onPaid;
  final bool showSectionTitle;

  @override
  ConsumerState<CheckoutRazorpayPaySection> createState() =>
      _CheckoutRazorpayPaySectionState();
}

class _CheckoutRazorpayPaySectionState
    extends ConsumerState<CheckoutRazorpayPaySection> {
  bool _paying = false;

  Future<void> _pay() async {
    if (_paying) return;
    setState(() => _paying = true);
    try {
      final profile = ref.read(profileProvider);
      final onboarding = ref.read(onboardingProvider);
      await collectRazorpayForOrder(
        repository: ref.read(checkoutOrderRepositoryProvider),
        orderId: widget.orderId,
        contact: profile.phone.isNotEmpty
            ? profile.phone
            : onboarding.phoneNumber,
        email: profile.email,
        customerName: profile.name.isNotEmpty
            ? profile.name
            : onboarding.fullName,
      );
      widget.onPaid?.call();
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Payment captured')));
    } on StateError catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.message)));
    } on ApiException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.message)));
    } on Object catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.toString())));
    } finally {
      if (mounted) {
        setState(() => _paying = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.showSectionTitle) ...[
          const ConfirmationSectionTitle(title: '3. Pay with Razorpay'),
          VGapPx(8),
        ],
        Padding(
          padding: EdgeInsets.symmetric(horizontal: r.rw(16)),
          child: FilledButton(
            key: const Key('order-pay-now-button'),
            onPressed: _paying ? null : _pay,
            child: Text(_paying ? 'Opening Razorpay…' : 'Pay now'),
          ),
        ),
      ],
    );
  }
}
