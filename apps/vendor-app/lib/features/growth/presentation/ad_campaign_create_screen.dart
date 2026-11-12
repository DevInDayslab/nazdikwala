import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/media/image_crop_spec.dart';
import '../../../core/network/api_url_resolver.dart';
import '../../../core/network/media_upload_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import '../../catalog/application/catalog_provider.dart';
import '../../catalog/domain/catalog_item.dart';
import '../../onboarding/data/shop_photo_picker_service.dart';
import '../../onboarding/domain/store_banner_image.dart';
import '../../onboarding/presentation/shop_photo_crop_screen.dart';
import '../../vendor/application/vendor_profile_provider.dart';
import '../application/growth_ads_provider.dart';
import '../domain/growth_ads.dart';

enum _BannerSource { shop, upload }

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
  String? _categoryId;
  String? _jobId;
  _BannerSource _bannerSource = _BannerSource.shop;
  String? _posterPath;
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

  String? _shopBannerUrl() {
    final url = ref.read(myVendorProvider).asData?.value?.coverImageUrl;
    if (url == null || url.trim().isEmpty) return null;
    return url;
  }

  String? _productPhotoUrl(List<CatalogItem> items) {
    if (_productId == null) return null;
    for (final item in items) {
      if (item.id == _productId) {
        final url = item.imageUrl;
        if (url == null || url.trim().isEmpty) return null;
        return url;
      }
    }
    return null;
  }

  Future<void> _pickPoster() async {
    final source = await showModalBottomSheet<ShopPhotoPickSource>(
      context: context,
      backgroundColor: AppColors.surface,
      builder: (context) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(LucideIcons.image),
                title: const Text('Choose from gallery'),
                onTap: () =>
                    Navigator.pop(context, ShopPhotoPickSource.gallery),
              ),
              ListTile(
                leading: const Icon(LucideIcons.camera),
                title: const Text('Take a photo'),
                onTap: () =>
                    Navigator.pop(context, ShopPhotoPickSource.camera),
              ),
            ],
          ),
        );
      },
    );
    if (!mounted || source == null) return;

    try {
      final picked =
          await ref.read(shopPhotoPickerServiceProvider).pickImage(source);
      if (!mounted || picked == null) return;
      final bytes = await File(picked).length();
      if (!mounted) return;
      if (bytes > StoreBannerImage.maxBytes) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Poster must be 5 MB or smaller.')),
        );
        return;
      }
      final cropped = await Navigator.of(context).push<String>(
        MaterialPageRoute(
          builder: (_) => ShopPhotoCropScreen(
            sourcePath: picked,
            spec: ImageCropSpec.storeBanner,
          ),
        ),
      );
      if (!mounted || cropped == null) return;
      setState(() => _posterPath = cropped);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Couldn’t use this photo. Try another.')),
      );
    }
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
    if (_type == AdPromotionType.category && _categoryId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Select a category to boost')),
      );
      return;
    }
    if (_type == AdPromotionType.job && _jobId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Select a job to boost')),
      );
      return;
    }

    final catalog = ref.read(catalogProvider).asData?.value ?? const <CatalogItem>[];
    if (_bannerSource == _BannerSource.shop) {
      if (_type == AdPromotionType.product &&
          _productPhotoUrl(catalog) == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'This product has no photo. Upload a poster or add a product photo first.',
            ),
          ),
        );
        return;
      }
      if (_type != AdPromotionType.product && _shopBannerUrl() == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'This shop has no banner yet. Upload a poster or add a shop banner first.',
            ),
          ),
        );
        return;
      }
    } else if (_posterPath == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pick a poster to show on this ad')),
      );
      return;
    }

    setState(() => _submitting = true);
    try {
      String? imageUrl;
      if (_bannerSource == _BannerSource.upload && _posterPath != null) {
        imageUrl = await ref.read(mediaUploadServiceProvider).uploadImageFile(
          filePath: _posterPath!,
          purpose: 'vendor_banner',
        );
      }
      await createAdCampaign(
        ref,
        name: name,
        adType: _type,
        productId: _productId,
        categoryId: _categoryId,
        jobId: _jobId,
        imageUrl: imageUrl,
        budgetRupees: budget,
        dailyBudgetRupees: dailyBudget,
        bidRupees: bid,
        startsAt: _startsAt,
        endsAt: _endsAt,
      );
      if (!mounted) return;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Submitted for review')),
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
    final shopBanner = ref.watch(myVendorProvider).asData?.value?.coverImageUrl;
    final items = catalog.asData?.value ?? const <CatalogItem>[];
    final categories = ref.watch(adCategoriesProvider);
    final jobs = ref.watch(vendorJobsListProvider);
    final previewUrl = _bannerSource == _BannerSource.upload
        ? _posterPath
        : (_type == AdPromotionType.product
            ? _productPhotoUrl(items)
            : shopBanner);
    final showTypeToggle = _type == AdPromotionType.vendor ||
        _type == AdPromotionType.product;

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
            if (showTypeToggle)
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
              )
            else
              Text(
                _type.title,
                style: GoogleFonts.inter(fontWeight: FontWeight.w700),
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
            if (_type == AdPromotionType.category) ...[
              VGapPx(16),
              Text(
                'Select category',
                style: GoogleFonts.inter(fontWeight: FontWeight.w600),
              ),
              VGapPx(8),
              categories.when(
                data: (items) {
                  if (items.isEmpty) {
                    return Text(
                      'No categories available yet.',
                      style: GoogleFonts.inter(color: AppColors.textSecondary),
                    );
                  }
                  return DropdownButtonFormField<String>(
                    initialValue: _categoryId,
                    items: items
                        .map(
                          (item) => DropdownMenuItem(
                            value: item.id,
                            child: Text(item.name),
                          ),
                        )
                        .toList(),
                    onChanged: (value) => setState(() => _categoryId = value),
                    decoration: const InputDecoration(
                      border: OutlineInputBorder(),
                    ),
                  );
                },
                loading: () => const LinearProgressIndicator(),
                error: (error, _) => Text('Could not load categories: $error'),
              ),
            ],
            if (_type == AdPromotionType.job) ...[
              VGapPx(16),
              Text(
                'Select job',
                style: GoogleFonts.inter(fontWeight: FontWeight.w600),
              ),
              VGapPx(8),
              jobs.when(
                data: (items) {
                  final active = items
                      .where((item) => (item['status'] as String?) == 'ACTIVE')
                      .toList();
                  if (active.isEmpty) {
                    return Text(
                      'Post a job before boosting one.',
                      style: GoogleFonts.inter(color: AppColors.textSecondary),
                    );
                  }
                  return DropdownButtonFormField<String>(
                    initialValue: _jobId,
                    items: active
                        .map(
                          (item) => DropdownMenuItem(
                            value: item['id'] as String?,
                            child: Text(item['title'] as String? ?? 'Job'),
                          ),
                        )
                        .toList(),
                    onChanged: (value) => setState(() => _jobId = value),
                    decoration: const InputDecoration(
                      border: OutlineInputBorder(),
                    ),
                  );
                },
                loading: () => const LinearProgressIndicator(),
                error: (error, _) => Text('Could not load jobs: $error'),
              ),
            ],
            VGapPx(20),
            Text(
              'Ad banner',
              style: GoogleFonts.inter(fontWeight: FontWeight.w600),
            ),
            VGapPx(4),
            Text(
              'Shown on the customer Home sponsored card.',
              style: GoogleFonts.inter(color: AppColors.textSecondary),
            ),
            VGapPx(10),
            SegmentedButton<_BannerSource>(
              segments: [
                ButtonSegment(
                  value: _BannerSource.shop,
                  label: Text(
                    _type == AdPromotionType.product
                        ? 'Product photo'
                        : 'Shop banner',
                  ),
                ),
                const ButtonSegment(
                  value: _BannerSource.upload,
                  label: Text('Upload poster'),
                ),
              ],
              selected: {_bannerSource},
              onSelectionChanged: (value) {
                setState(() => _bannerSource = value.first);
              },
            ),
            VGapPx(12),
            _AdBannerPreview(
              imageUrl: previewUrl,
              emptyLabel: _bannerSource == _BannerSource.upload
                  ? 'Tap to upload a poster'
                  : (_type == AdPromotionType.product
                      ? 'No product photo yet'
                      : 'No shop banner yet'),
              onTap: _bannerSource == _BannerSource.upload ? _pickPoster : null,
            ),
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

class _AdBannerPreview extends StatelessWidget {
  const _AdBannerPreview({
    required this.emptyLabel,
    this.imageUrl,
    this.onTap,
  });

  final String? imageUrl;
  final String emptyLabel;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    return Material(
      key: const Key('ad_banner_preview'),
      color: const Color(0xFFF0F1F5),
      borderRadius: BorderRadius.circular(r.radiusMd),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: AspectRatio(
          aspectRatio: StoreBannerImage.aspectRatio,
          child: imageUrl == null || imageUrl!.isEmpty
              ? Center(
                  child: Text(
                    emptyLabel,
                    style: GoogleFonts.inter(color: AppColors.textSecondary),
                  ),
                )
              : _BannerImage(url: imageUrl!),
        ),
      ),
    );
  }
}

class _BannerImage extends StatelessWidget {
  const _BannerImage({required this.url});

  final String url;

  @override
  Widget build(BuildContext context) {
    if (!url.startsWith('http') &&
        !url.startsWith('assets/') &&
        !url.startsWith('/') &&
        File(url).existsSync()) {
      return Image.file(File(url), fit: BoxFit.cover, width: double.infinity);
    }

    final resolved = ApiUrlResolver.resolve(url) ?? url;
    if (resolved.startsWith('assets/')) {
      return Image.asset(resolved, fit: BoxFit.cover, width: double.infinity);
    }

    return CachedNetworkImage(
      imageUrl: resolved,
      fit: BoxFit.cover,
      width: double.infinity,
      fadeInDuration: Duration.zero,
      fadeOutDuration: Duration.zero,
      placeholder: (context, url) => const ColoredBox(color: Color(0xFFF0F1F5)),
      errorWidget: (context, url, error) =>
          const ColoredBox(color: Color(0xFFF0F1F5)),
    );
  }
}
