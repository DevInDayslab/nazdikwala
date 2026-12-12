import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/config/app_config.dart';
import '../../../core/payments/razorpay_checkout.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import '../../onboarding/application/onboarding_provider.dart';
import '../application/profile_provider.dart';
import 'widgets/profile_widgets.dart';

class WalletScreen extends ConsumerStatefulWidget {
  const WalletScreen({super.key});

  @override
  ConsumerState<WalletScreen> createState() => _WalletScreenState();
}

class _WalletScreenState extends ConsumerState<WalletScreen> {
  var _busy = false;

  Future<void> _topUp(int rupees) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      if (!AppConfig.useApi) {
        ref.read(profileProvider.notifier).addMockWalletTopUp(rupees);
        if (!mounted) return;
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Added ₹$rupees in demo mode')));
        return;
      }

      final session = await ref
          .read(profileProvider.notifier)
          .createWalletTopUp(rupees);
      if (session.captured) {
        await ref.read(profileProvider.notifier).refreshWallet();
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Added ₹$rupees to your wallet')),
        );
        return;
      }

      final profile = ref.read(profileProvider);
      final onboarding = ref.read(onboardingProvider);
      final result = await RazorpayCheckout().open(
        keyId: session.keyId,
        amountMinor: session.amountMinor,
        orderId: session.razorpayOrderId,
        name: 'Gloxal Wallet',
        contact: profile.phone.isNotEmpty
            ? profile.phone
            : onboarding.phoneNumber,
        email: profile.email,
        customerName: profile.name.isNotEmpty
            ? profile.name
            : onboarding.fullName,
      );
      await ref
          .read(profileProvider.notifier)
          .confirmWalletTopUp(
            razorpayOrderId: result.orderId.isEmpty
                ? session.razorpayOrderId
                : result.orderId,
            razorpayPaymentId: result.paymentId,
            razorpaySignature: result.signature,
          );
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Added ₹$rupees to your wallet')));
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.toString())));
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(profileProvider);
    final r = context.r;

    return ProfileSubScreenScaffold(
      title: 'Wallet',
      child: ListView(
        padding: r.screenPadding.copyWith(top: r.rh(12), bottom: r.rh(24)),
        children: [
          Container(
            padding: EdgeInsets.all(r.rw(16)),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(r.radiusLg),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Available balance',
                  style: GoogleFonts.figtree(
                    fontSize: r.sp(13),
                    color: AppColors.textMuted,
                  ),
                ),
                VGapPx(6),
                Text(
                  '₹${profile.walletBalance}',
                  style: GoogleFonts.figtree(
                    fontSize: r.sp(28),
                    fontWeight: FontWeight.w800,
                    color: AppColors.homeNavy,
                  ),
                ),
              ],
            ),
          ),
          VGapPx(16),
          Text(
            'Top up',
            style: GoogleFonts.figtree(
              fontSize: r.sp(14),
              fontWeight: FontWeight.w700,
            ),
          ),
          VGapPx(10),
          Row(
            children: [
              for (final amount in [100, 200, 500]) ...[
                Expanded(
                  child: OutlinedButton(
                    onPressed: _busy ? null : () => _topUp(amount),
                    child: Text('₹$amount'),
                  ),
                ),
                if (amount != 500) HGapPx(8),
              ],
            ],
          ),
          VGapPx(22),
          Text(
            'Transactions',
            style: GoogleFonts.figtree(
              fontSize: r.sp(14),
              fontWeight: FontWeight.w700,
            ),
          ),
          VGapPx(10),
          if (profile.transactions.isEmpty)
            const ProfileEmptyState(
              title: 'No wallet activity yet',
              subtitle: 'Top up to add money for later use',
              icon: LucideIcons.wallet,
            )
          else
            ...profile.transactions.map((txn) {
              final credit = txn.amount >= 0;
              return ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(txn.title),
                subtitle: Text(
                  '${txn.date.day}/${txn.date.month}/${txn.date.year}',
                ),
                trailing: Text(
                  '${credit ? '+' : ''}₹${txn.amount.abs()}',
                  style: GoogleFonts.figtree(
                    fontWeight: FontWeight.w700,
                    color: credit ? AppColors.success : AppColors.error,
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }
}
