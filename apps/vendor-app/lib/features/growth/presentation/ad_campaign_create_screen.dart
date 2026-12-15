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

class _AdCampaignCreateScreenState
    extends ConsumerState<AdCampaignCreateScreen> {
  final _nameController = TextEditingController();
  final _headlineController = TextEditingController();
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
    // A banner is a poster with a headline, so start on the upload option.
    if (_type == AdPromotionType.banner) _bannerSource = _BannerSource.upload;
    _endsAt = DateTime.now().add(const Duration(days: 7));
  }

  @override
  void dispose() {
    _nameController.dispose();
    _headlineController.dispose();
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
                onTap: () => Navigator.pop(context, ShopPhotoPickSource.camera),
              ),
            ],
          ),
        );
      },
    );
    if (!mounted || source == null) return;

    try {
      final picked = await ref
          .read(shopPhotoPickerServiceProvider)
          .pickImage(source);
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
    if (_type == AdPromotionType.banner &&
        _headlineController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Add a headline for your banner')),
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
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Select a job to boost')));
      return;
    }

    final catalog =
        ref.read(catalogProvider).asData?.value ?? const <CatalogItem>[];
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
        imageUrl = await ref
            .read(mediaUploadServiceProvider)
            .uploadImageFile(filePath: _posterPath!, purpose: 'vendor_banner');
      }
      await createAdCampaign(
        ref,
        name: name,
        adType: _type,
        productId: _productId,
        categoryId: _categoryId,
        jobId: _jobId,
        imageUrl: imageUrl,
        title: _type == AdPromotionType.banner
            ? _headlineController.text.trim()
            : null,
        budgetRupees: budget,
        dailyBudgetRupees: dailyBudget,
        bidRupees: bid,
        startsAt: _startsAt,
        endsAt: _endsAt,
      );
      if (!mounted) return;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Submitted for review')));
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
    final showTypeToggle =
        _type == AdPromotionType.vendor || _type == AdPromotionType.product;

    final isBanner = _type == AdPromotionType.banner;

    InputDecoration field(String label, {String? prefix, String? helper}) =>
        InputDecoration(
          labelText: label,
          prefixText: prefix,
          helperText: helper,
          helperMaxLines: 2,
          filled: true,
          fillColor: AppColors.surface,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(r.rw(12)),
            borderSide: const BorderSide(color: AppColors.border),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(r.rw(12)),
            borderSide: const BorderSide(color: AppColors.border),
          ),
        );

    Widget select<T>({
      required String hint,
      required T? value,
      required List<({T id, String label})> options,
      required ValueChanged<T?> onChanged,
    }) => DropdownButtonFormField<T>(
      initialValue: value,
      isExpanded: true,
      hint: Text(hint),
      items: [
        for (final option in options)
          DropdownMenuItem(
            value: option.id,
            child: Text(
              option.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
      ],
      onChanged: onChanged,
      decoration: field(''),
    );

    Widget hintText(String text) => Text(
      text,
      style: GoogleFonts.inter(
        fontSize: r.sp(13),
        color: AppColors.textSecondary,
      ),
    );

    final walletLine = wallet.when(
      data: (data) {
        final empty = data.balanceRupees <= 0;
        return Container(
          key: const Key('ad_wallet_create_balance'),
          padding: EdgeInsets.symmetric(
            horizontal: r.rw(14),
            vertical: r.rh(10),
          ),
          decoration: BoxDecoration(
            color: empty ? AppColors.errorBg : AppColors.infoBg,
            borderRadius: BorderRadius.circular(r.rw(12)),
          ),
          child: Row(
            children: [
              Icon(
                LucideIcons.wallet,
                size: r.sp(18),
                color: empty ? AppColors.error : AppColors.info,
              ),
              HGapPx(10),
              Expanded(
                child: Text(
                  empty
                      ? 'Ad Wallet is empty. Top up from Growth & Ads before clicks can be served.'
                      : 'Ad Wallet balance: ₹${data.balanceRupees}',
                  style: GoogleFonts.inter(
                    fontSize: r.sp(13),
                    fontWeight: FontWeight.w600,
                    color: empty ? AppColors.error : AppColors.info,
                  ),
                ),
              ),
            ],
          ),
        );
      },
      loading: () => const SizedBox.shrink(),
      error: (_, _) => const SizedBox.shrink(),
    );

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        scrolledUnderElevation: 0,
        title: Text(
          'New campaign',
          style: GoogleFonts.inter(fontWeight: FontWeight.w800),
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: EdgeInsets.fromLTRB(r.rw(16), r.rh(8), r.rw(16), r.rh(12)),
          child: FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.brandOrange,
              foregroundColor: Colors.white,
              minimumSize: Size.fromHeight(r.buttonHeight),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(r.rw(14)),
              ),
            ),
            onPressed: _submitting ? null : _submit,
            icon: _submitting
                ? SizedBox(
                    width: r.rw(16),
                    height: r.rw(16),
                    child: const CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : Icon(LucideIcons.rocket, size: r.sp(18)),
            label: const Text('Submit campaign'),
          ),
        ),
      ),
      body: SingleChildScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: EdgeInsets.fromLTRB(r.rw(16), r.rh(4), r.rw(16), r.rh(24)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              _type.title,
              style: GoogleFonts.inter(
                fontSize: r.sp(22),
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
            VGapPx(4),
            hintText(_type.description),
            VGapPx(14),
            walletLine,
            VGapPx(18),
            if (showTypeToggle) ...[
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
                onSelectionChanged: (value) =>
                    setState(() => _type = value.first),
              ),
              VGapPx(18),
            ],
            if (_type == AdPromotionType.product)
              _FormSection(
                title: 'Product',
                child: catalog.when(
                  data: (items) => items.isEmpty
                      ? hintText(
                          'Add a product in Catalog before promoting one.',
                        )
                      : select<String>(
                          hint: 'Choose a product',
                          value: _productId,
                          options: [
                            for (final item in items)
                              (id: item.id, label: item.name),
                          ],
                          onChanged: (value) =>
                              setState(() => _productId = value),
                        ),
                  loading: () => const LinearProgressIndicator(),
                  error: (error, _) => hintText('Could not load products.'),
                ),
              ),
            if (_type == AdPromotionType.category)
              _FormSection(
                title: 'Category',
                child: categories.when(
                  data: (items) => items.isEmpty
                      ? hintText('No categories available yet.')
                      : select<String>(
                          hint: 'Choose a category',
                          value: _categoryId,
                          options: [
                            for (final item in items)
                              (id: item.id, label: item.name),
                          ],
                          onChanged: (value) =>
                              setState(() => _categoryId = value),
                        ),
                  loading: () => const LinearProgressIndicator(),
                  error: (error, _) => hintText('Could not load categories.'),
                ),
              ),
            if (_type == AdPromotionType.job)
              _FormSection(
                title: 'Job',
                child: jobs.when(
                  data: (items) {
                    final active = items
                        .where((i) => (i['status'] as String?) == 'ACTIVE')
                        .toList();
                    return active.isEmpty
                        ? hintText('Post a job before boosting one.')
                        : select<String>(
                            hint: 'Choose a job',
                            value: _jobId,
                            options: [
                              for (final item in active)
                                (
                                  id: item['id'] as String,
                                  label: item['title'] as String? ?? 'Job',
                                ),
                            ],
                            onChanged: (value) =>
                                setState(() => _jobId = value),
                          );
                  },
                  loading: () => const LinearProgressIndicator(),
                  error: (error, _) => hintText('Could not load jobs.'),
                ),
              ),
            if (isBanner)
              _FormSection(
                title: 'Headline',
                subtitle: 'The big text on your banner.',
                child: TextField(
                  controller: _headlineController,
                  maxLength: 60,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: field(
                    'Headline',
                  ).copyWith(hintText: 'e.g. Diwali sale, up to 40% off'),
                ),
              ),
            _FormSection(
              title: 'Budget and bidding',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextField(
                    controller: _nameController,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: field('Campaign name'),
                  ),
                  VGapPx(12),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _budgetController,
                          keyboardType: TextInputType.number,
                          decoration: field('Total budget', prefix: '₹ '),
                        ),
                      ),
                      HGapPx(12),
                      Expanded(
                        child: TextField(
                          controller: _dailyBudgetController,
                          keyboardType: TextInputType.number,
                          decoration: field('Daily budget', prefix: '₹ '),
                        ),
                      ),
                    ],
                  ),
                  VGapPx(12),
                  TextField(
                    controller: _bidController,
                    keyboardType: TextInputType.number,
                    decoration: field(
                      'Bid per click',
                      prefix: '₹ ',
                      helper:
                          'You pay this when someone taps your ad. A higher bid shows your ad more often.',
                    ),
                  ),
                ],
              ),
            ),
            _FormSection(
              title: 'Ad poster',
              subtitle: isBanner
                  ? 'Shown in the carousel at the top of the customer Home. A wide poster (16:9) looks best.'
                  : 'Shown on the customer Home sponsored card.',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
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
                    onSelectionChanged: (value) =>
                        setState(() => _bannerSource = value.first),
                  ),
                  VGapPx(12),
                  _AdBannerPreview(
                    imageUrl: previewUrl,
                    emptyLabel: _bannerSource == _BannerSource.upload
                        ? 'Tap to upload a poster'
                        : (_type == AdPromotionType.product
                              ? 'No product photo yet'
                              : 'No shop banner yet'),
                    onTap: _bannerSource == _BannerSource.upload
                        ? _pickPoster
                        : null,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A titled block of the campaign form.
class _FormSection extends StatelessWidget {
  const _FormSection({required this.title, this.subtitle, required this.child});

  final String title;
  final String? subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    return Padding(
      padding: EdgeInsets.only(bottom: r.rh(18)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            title,
            style: GoogleFonts.inter(
              fontSize: r.sp(15),
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          if (subtitle != null) ...[
            VGapPx(2),
            Text(
              subtitle!,
              style: GoogleFonts.inter(
                fontSize: r.sp(13),
                color: AppColors.textSecondary,
              ),
            ),
          ],
          VGapPx(10),
          child,
        ],
      ),
    );
  }
}

class _AdBannerPreview extends StatelessWidget {
  const _AdBannerPreview({required this.emptyLabel, this.imageUrl, this.onTap});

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
