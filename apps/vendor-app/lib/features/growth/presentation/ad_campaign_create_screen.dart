import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import '../../catalog/application/catalog_provider.dart';
import '../application/growth_ads_provider.dart';
import '../domain/growth_ads.dart';

class AdCampaignCreateScreen extends ConsumerStatefulWidget {
  const AdCampaignCreateScreen({
    super.key,
    this.initialType = AdPromotionType.vendor,
  });

  final AdPromotionType initialType;

  @override
  ConsumerState<AdCampaignCreateScreen> createState() =>
      _AdCampaignCreateScreenState();
}

class _AdCampaignCreateScreenState extends ConsumerState<AdCampaignCreateScreen> {
  final _nameController = TextEditingController();
  final _budgetController = TextEditingController(text: '500');
  final _dailyBudgetController = TextEditingController(text: '200');
  final _bidController = TextEditingController(text: '5');
  late AdPromotionType _type;
  String? _productId;
  final DateTime _startsAt = DateTime.now();
  DateTime? _endsAt;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    _type = widget.initialType;
    _endsAt = DateTime.now().add(const Duration(days: 7));
  }

  @override
  void dispose() {
    _nameController.dispose();
    _budgetController.dispose();
    _dailyBudgetController.dispose();
    _bidController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final name = _nameController.text.trim();
    final budget = int.tryParse(_budgetController.text.trim());
    final dailyBudget = int.tryParse(_dailyBudgetController.text.trim());
    final bid = int.tryParse(_bidController.text.trim());

    if (name.length < 3 || budget == null || bid == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a valid name, budget, and bid')),
      );
      return;
    }
    final wallet = ref.read(adWalletProvider).asData?.value;
    if (wallet != null && wallet.balanceRupees < bid) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Ad Wallet has ₹${wallet.balanceRupees}. Top up at least ₹$bid to cover one click.',
          ),
        ),
      );
      return;
    }
    if (_type == AdPromotionType.product && _productId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Select a product to promote')),
      );
      return;
    }

    setState(() => _submitting = true);
    try {
      await createAdCampaign(
        ref,
        name: name,
        adType: _type,
        productId: _productId,
        budgetRupees: budget,
        dailyBudgetRupees: dailyBudget,
        bidRupees: bid,
        startsAt: _startsAt,
        endsAt: _endsAt,
      );
      if (!mounted) return;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Campaign created')),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to create campaign: $error')),
      );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final catalog = ref.watch(catalogProvider);
    final wallet = ref.watch(adWalletProvider);

    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        title: Text(
          'Create Campaign',
          style: GoogleFonts.inter(fontWeight: FontWeight.w700),
        ),
      ),
      body: SingleChildScrollView(
        padding: r.screenInsets(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SegmentedButton<AdPromotionType>(
              segments: const [
                ButtonSegment(
                  value: AdPromotionType.vendor,
                  label: Text('Shop'),
                ),
                ButtonSegment(
                  value: AdPromotionType.product,
                  label: Text('Product'),
                ),
              ],
              selected: {_type},
              onSelectionChanged: (value) {
                setState(() => _type = value.first);
              },
            ),
            VGapPx(16),
            wallet.when(
              data: (data) => Text(
                data.balanceRupees <= 0
                    ? 'Ad Wallet is empty. Top up from Growth & Ads before clicks can be served.'
                    : 'Ad Wallet balance: ₹${data.balanceRupees}',
                key: const Key('ad_wallet_create_balance'),
                style: GoogleFonts.inter(
                  color: data.balanceRupees <= 0
                      ? AppColors.error
                      : AppColors.textSecondary,
                ),
              ),
              loading: () => const SizedBox.shrink(),
              error: (_, _) => const SizedBox.shrink(),
            ),
            VGapPx(12),
            TextField(
              controller: _nameController,
              decoration: const InputDecoration(labelText: 'Campaign name'),
            ),
            VGapPx(12),
            TextField(
              controller: _budgetController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Total budget (₹)',
              ),
            ),
            VGapPx(12),
            TextField(
              controller: _dailyBudgetController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Daily budget (₹)',
              ),
            ),
            VGapPx(12),
            TextField(
              controller: _bidController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'CPC bid (₹ per click)',
              ),
            ),
            if (_type == AdPromotionType.product) ...[
              VGapPx(16),
              Text(
                'Select product',
                style: GoogleFonts.inter(fontWeight: FontWeight.w600),
              ),
              VGapPx(8),
              catalog.when(
                data: (items) {
                  if (items.isEmpty) {
                    return Text(
                      'Add a product in Catalog before promoting one.',
                      style: GoogleFonts.inter(color: AppColors.textSecondary),
                    );
                  }
                  return DropdownButtonFormField<String>(
                    initialValue: _productId,
                    items: items
                        .map(
                          (item) => DropdownMenuItem(
                            value: item.id,
                            child: Text(item.name),
                          ),
                        )
                        .toList(),
                    onChanged: (value) => setState(() => _productId = value),
                    decoration: const InputDecoration(
                      border: OutlineInputBorder(),
                    ),
                  );
                },
                loading: () => const LinearProgressIndicator(),
                error: (error, _) => Text('Could not load products: $error'),
              ),
            ],
            VGapPx(24),
            FilledButton.icon(
              onPressed: _submitting ? null : _submit,
              icon: _submitting
                  ? SizedBox(
                      width: r.rw(16),
                      height: r.rw(16),
                      child: const CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Icon(LucideIcons.rocket, size: r.sp(18)),
              label: const Text('Submit campaign'),
            ),
          ],
        ),
      ),
    );
  }
}
