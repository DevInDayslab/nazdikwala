import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/config/app_config.dart';
import '../../../core/network/api_client.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import '../../catalog/data/vendor_integrations_repository.dart';
import '../application/vendor_onboarding_provider.dart';
import '../domain/catalog_product.dart';
import '../domain/onboarding_steps.dart';
import '../domain/vendor_business_category.dart';
import 'fulfillment_payment_screen.dart';
import 'product_request_screen.dart';

class CatalogSetupScreen extends ConsumerStatefulWidget {
  const CatalogSetupScreen({
    super.key,
    required this.vertical,
    required this.categoryId,
    this.shopName = 'Sharma General Store',
    this.customTypeLabel,
  });

  final BusinessCategory vertical;
  final String categoryId;
  final String shopName;
  final String? customTypeLabel;

  @override
  ConsumerState<CatalogSetupScreen> createState() => _CatalogSetupScreenState();
}

class _CatalogSetupScreenState extends ConsumerState<CatalogSetupScreen> {
  late final CategoryCatalog _catalog;

  // Retail
  late final TextEditingController _searchController;
  late String _selectedFilter;
  final Set<String> _addedProductIds = {};
  bool _billingBabaConnected = false;

  // Services
  late final TextEditingController _serviceNameController;
  late final TextEditingController _servicePriceController;
  final List<_CustomServiceEntry> _customServices = [];

  // Food
  bool _advanceTableBooking = true;
  bool _menuPhotoUploaded = false;
  final List<_CustomMenuEntry> _customMenuItems = [];

  @override
  void initState() {
    super.initState();
    _catalog = CatalogSetupMockData.forCategoryId(widget.categoryId);
    _selectedFilter = _catalog.filters.first;
    _searchController = TextEditingController();
    _searchController.addListener(() => setState(() {}));
    _serviceNameController = TextEditingController();
    _servicePriceController = TextEditingController();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _serviceNameController.dispose();
    _servicePriceController.dispose();
    super.dispose();
  }

  Future<void> _toggleBillingBaba() async {
    if (!AppConfig.useApi) {
      setState(() => _billingBabaConnected = !_billingBabaConnected);
      return;
    }

    try {
      final repo = ref.read(vendorIntegrationsRepositoryProvider);
      if (_billingBabaConnected) {
        final status = await repo.getBillingBabaStatus();
        setState(() => _billingBabaConnected = status.connected);
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              status.connected
                  ? 'Billing Baba integration is active'
                  : 'Billing Baba is disconnected',
            ),
          ),
        );
        return;
      }

      final result = await repo.connectBillingBaba();
      setState(() => _billingBabaConnected = result.connected);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(result.message ?? 'Billing Baba connection queued'),
        ),
      );
    } on ApiException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.message)),
      );
    }
  }

  String get _categoryEyebrow =>
      VendorBusinessCategories.verticalEyebrow(widget.vertical);

  List<CatalogProduct> get _filteredRetailProducts {
    final query = _searchController.text.trim().toLowerCase();
    return _catalog.products.where((product) {
      final matchesCategory =
          _selectedFilter == 'All' || product.filterId == _selectedFilter;
      final matchesQuery =
          query.isEmpty || product.name.toLowerCase().contains(query);
      return matchesCategory && matchesQuery;
    }).toList();
  }

  void _toggleProduct(String id) {
    setState(() {
      if (_addedProductIds.contains(id)) {
        _addedProductIds.remove(id);
      } else {
        _addedProductIds.add(id);
      }
    });
  }

  void _addCustomService() {
    final name = _serviceNameController.text.trim();
    final price = int.tryParse(_servicePriceController.text.trim());
    if (name.isEmpty || price == null || price <= 0) return;
    setState(() {
      _customServices.add(_CustomServiceEntry(name: name, priceRupees: price));
      _serviceNameController.clear();
      _servicePriceController.clear();
    });
  }

  void _addMenuItemPlaceholder() {
    setState(() {
      _customMenuItems.add(
        _CustomMenuEntry(
          name: 'New item ${_customMenuItems.length + 1}',
          priceRupees: 0,
        ),
      );
    });
  }

  List<OnboardingCatalogItem> _collectSelectedCatalogItems() {
    switch (widget.vertical) {
      case BusinessCategory.retail:
        return [
          for (final product in _catalog.products)
            if (_addedProductIds.contains(product.id))
              OnboardingCatalogItem(
                name: product.name,
                priceRupees: product.mrpRupees,
              ),
        ];
      case BusinessCategory.services:
        return [
          for (final product in _catalog.products)
            OnboardingCatalogItem(
              name: product.name,
              priceRupees: product.mrpRupees,
              isService: true,
            ),
          for (final custom in _customServices)
            OnboardingCatalogItem(
              name: custom.name,
              priceRupees: custom.priceRupees,
              isService: true,
            ),
        ];
      case BusinessCategory.food:
        return [
          for (final product in _catalog.products)
            OnboardingCatalogItem(
              name: product.name,
              priceRupees: product.mrpRupees,
            ),
          for (final item in _customMenuItems)
            if (item.priceRupees > 0)
              OnboardingCatalogItem(
                name: item.name,
                priceRupees: item.priceRupees,
              ),
        ];
    }
  }

  void _onNext() {
    final items = _collectSelectedCatalogItems();
    ref.read(vendorOnboardingDraftProvider.notifier).update(
          (draft) => draft.copyWith(
            selectedCatalogItems: items,
            supportsBooking: widget.vertical == BusinessCategory.food
                ? _advanceTableBooking
                : draft.supportsBooking,
          ),
        );
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => FulfillmentPaymentScreen(
          vertical: widget.vertical,
          categoryId: widget.categoryId,
          shopName: widget.shopName,
          customTypeLabel: widget.customTypeLabel,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: AppColors.surface,
        body: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              VGapPx(16),
              Padding(
                padding: r.screenPadding,
                child: Row(
                  children: [
                    const _BackButton(),
                    HGapPx(12),
                    const Expanded(
                      child: _StepProgress(
                        currentStep: OnboardingSteps.catalog,
                        totalSteps: OnboardingSteps.total,
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: r.screenPadding,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      VGapPx(28),
                      Text(
                        _categoryEyebrow,
                        style: GoogleFonts.inter(
                          fontSize: r.sp(11),
                          fontWeight: FontWeight.w700,
                          color: AppColors.brandOrange,
                          letterSpacing: 1.2,
                        ),
                      ),
                      VGapPx(8),
                      Text(
                        'Set up your catalog',
                        style: GoogleFonts.inter(
                          fontSize: r.sp(26),
                          fontWeight: FontWeight.w800,
                          color: AppColors.vendorDark,
                          height: 1.2,
                          letterSpacing: -0.4,
                        ),
                      ),
                      VGapPx(20),
                      switch (widget.vertical) {
                        BusinessCategory.retail => _buildRetailBody(r),
                        BusinessCategory.services => _buildServicesBody(r),
                        BusinessCategory.food => _buildFoodBody(r),
                      },
                      VGapPx(24),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: r.screenPadding,
                child: _NextButton(onPressed: _onNext),
              ),
              VGapPx(24),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRetailBody(AppResponsive r) {
    final products = _filteredRetailProducts;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _BillingBabaCard(
          connected: _billingBabaConnected,
          onConnect: _toggleBillingBaba,
        ),
        VGapPx(16),
        _SearchField(
          controller: _searchController,
          hintText: _catalog.searchHint,
        ),
        VGapPx(14),
        _CategoryFilters(
          categories: _catalog.filters,
          selected: _selectedFilter,
          onSelected: (value) => setState(() => _selectedFilter = value),
        ),
        VGapPx(16),
        _MissingProductBanner(
          onTap: () {
            Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => ProductRequestScreen(
                  categorySlug: widget.categoryId,
                ),
              ),
            );
          },
        ),
        VGapPx(16),
        if (products.isEmpty)
          Padding(
            padding: EdgeInsets.symmetric(vertical: r.rh(32)),
            child: Center(
              child: Text(
                'No products match your search',
                style: GoogleFonts.inter(
                  fontSize: r.sp(14),
                  fontWeight: FontWeight.w500,
                  color: AppColors.textSecondary,
                ),
              ),
            ),
          )
        else
          for (var i = 0; i < products.length; i++) ...[
            if (i > 0) VGapPx(10),
            _RetailProductRow(
              product: products[i],
              added: _addedProductIds.contains(products[i].id),
              onToggle: () => _toggleProduct(products[i].id),
            ),
          ],
      ],
    );
  }

  Widget _buildServicesBody(AppResponsive r) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < _catalog.products.length; i++) ...[
          if (i > 0) VGapPx(10),
          _ServicePriceCard(product: _catalog.products[i]),
        ],
        for (final custom in _customServices) ...[
          VGapPx(10),
          _ServicePriceCard(
            product: CatalogProduct(
              id: 'custom-${custom.name}',
              name: custom.name,
              mrpRupees: custom.priceRupees,
              filterId: 'All',
            ),
          ),
        ],
        VGapPx(14),
        _AddServiceForm(
          nameController: _serviceNameController,
          priceController: _servicePriceController,
          onAdd: _addCustomService,
        ),
      ],
    );
  }

  Widget _buildFoodBody(AppResponsive r) {
    final menuItems = [
      ..._catalog.products,
      for (final item in _customMenuItems)
        CatalogProduct(
          id: 'menu-${item.name}',
          name: item.name,
          mrpRupees: item.priceRupees,
          filterId: 'All',
        ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _MenuHackCard(
          uploaded: _menuPhotoUploaded,
          onUpload: () => setState(() => _menuPhotoUploaded = true),
        ),
        VGapPx(18),
        _MenuItemGrid(
          items: menuItems,
          onAddTap: _addMenuItemPlaceholder,
        ),
        VGapPx(20),
        _AdvanceBookingToggle(
          enabled: _advanceTableBooking,
          onChanged: (value) => setState(() => _advanceTableBooking = value),
        ),
      ],
    );
  }
}

class _CustomServiceEntry {
  const _CustomServiceEntry({required this.name, required this.priceRupees});

  final String name;
  final int priceRupees;
}

class _CustomMenuEntry {
  const _CustomMenuEntry({required this.name, required this.priceRupees});

  final String name;
  final int priceRupees;
}

class _BackButton extends StatelessWidget {
  const _BackButton();

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return GestureDetector(
      onTap: () => Navigator.maybePop(context),
      child: Tooltip(
        message: 'Back',
        child: Container(
          width: r.rw(38),
          height: r.rw(38),
          decoration: BoxDecoration(
            color: AppColors.background,
            borderRadius: BorderRadius.circular(r.radiusSm),
            border: Border.all(color: AppColors.border),
          ),
          child: Icon(
            Icons.chevron_left_rounded,
            size: r.sp(22),
            color: AppColors.textPrimary,
          ),
        ),
      ),
    );
  }
}

class _StepProgress extends StatelessWidget {
  const _StepProgress({
    required this.currentStep,
    required this.totalSteps,
  });

  final int currentStep;
  final int totalSteps;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Row(
      children: [
        Text(
          'Step $currentStep of $totalSteps',
          style: GoogleFonts.inter(
            fontSize: r.sp(13),
            fontWeight: FontWeight.w600,
            color: AppColors.textSecondary,
          ),
        ),
        HGapPx(12),
        Expanded(
          child: Row(
            children: List.generate(totalSteps, (index) {
              final isActive = index < currentStep;
              return Expanded(
                child: Container(
                  height: r.rh(4),
                  margin: EdgeInsets.only(left: index == 0 ? 0 : r.rw(4)),
                  decoration: BoxDecoration(
                    color: isActive
                        ? AppColors.brandOrange
                        : AppColors.border,
                    borderRadius: BorderRadius.circular(r.rw(4)),
                  ),
                ),
              );
            }),
          ),
        ),
      ],
    );
  }
}

class _BillingBabaCard extends StatelessWidget {
  const _BillingBabaCard({
    required this.connected,
    required this.onConnect,
  });

  final bool connected;
  final VoidCallback onConnect;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        horizontal: r.rw(14),
        vertical: r.rh(14),
      ),
      decoration: BoxDecoration(
        color: AppColors.vendorDark,
        borderRadius: BorderRadius.circular(r.rw(14)),
      ),
      child: Row(
        children: [
          Container(
            width: r.rw(36),
            height: r.rw(36),
            decoration: BoxDecoration(
              color: AppColors.brandOrange,
              borderRadius: BorderRadius.circular(r.rw(8)),
            ),
            alignment: Alignment.center,
            child: Text(
              'BB',
              style: GoogleFonts.inter(
                fontSize: r.sp(12),
                fontWeight: FontWeight.w800,
                color: Colors.white,
                letterSpacing: 0.4,
              ),
            ),
          ),
          HGapPx(12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Billing Baba POS',
                  style: GoogleFonts.inter(
                    fontSize: r.sp(14.5),
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
                VGapPx(2),
                Text(
                  connected
                      ? 'Inventory sync connected'
                      : 'Auto-sync your inventory',
                  style: GoogleFonts.inter(
                    fontSize: r.sp(12),
                    fontWeight: FontWeight.w400,
                    color: AppColors.vendorDarkTextMuted,
                  ),
                ),
              ],
            ),
          ),
          TextButton(
            key: const Key('billing_baba_connect'),
            onPressed: onConnect,
            style: TextButton.styleFrom(
              foregroundColor: AppColors.brandOrange,
              padding: EdgeInsets.symmetric(
                horizontal: r.rw(8),
                vertical: r.rh(4),
              ),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: Text(
              connected ? 'Disconnect' : 'Connect',
              style: GoogleFonts.inter(
                fontSize: r.sp(13.5),
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SearchField extends StatelessWidget {
  const _SearchField({
    required this.controller,
    required this.hintText,
  });

  final TextEditingController controller;
  final String hintText;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return TextField(
      controller: controller,
      style: GoogleFonts.inter(
        fontSize: r.sp(14.5),
        fontWeight: FontWeight.w500,
        color: AppColors.vendorDark,
      ),
      decoration: InputDecoration(
        hintText: hintText,
        hintStyle: GoogleFonts.inter(
          fontSize: r.sp(14.5),
          fontWeight: FontWeight.w400,
          color: AppColors.textMuted,
        ),
        prefixIcon: Icon(
          Icons.search_rounded,
          size: r.sp(22),
          color: AppColors.textMuted,
        ),
        filled: true,
        fillColor: AppColors.surface,
        contentPadding: EdgeInsets.symmetric(
          horizontal: r.rw(14),
          vertical: r.rh(14),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(r.rw(12)),
          borderSide: const BorderSide(color: AppColors.border, width: 1.2),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(r.rw(12)),
          borderSide: const BorderSide(color: AppColors.vendorDark, width: 1.5),
        ),
      ),
    );
  }
}

class _CategoryFilters extends StatelessWidget {
  const _CategoryFilters({
    required this.categories,
    required this.selected,
    required this.onSelected,
  });

  final List<String> categories;
  final String selected;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (var i = 0; i < categories.length; i++) ...[
            if (i > 0) HGapPx(8),
            _FilterChip(
              label: categories[i],
              selected: selected == categories[i],
              onTap: () => onSelected(categories[i]),
            ),
          ],
        ],
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(r.rw(20)),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 140),
          padding: EdgeInsets.symmetric(
            horizontal: r.rw(16),
            vertical: r.rh(9),
          ),
          decoration: BoxDecoration(
            color: selected ? AppColors.vendorDark : AppColors.background,
            borderRadius: BorderRadius.circular(r.rw(20)),
            border: Border.all(
              color: selected ? AppColors.vendorDark : AppColors.border,
            ),
          ),
          child: Text(
            label,
            style: GoogleFonts.inter(
              fontSize: r.sp(13),
              fontWeight: FontWeight.w600,
              color: selected ? Colors.white : AppColors.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}

class _RetailProductRow extends StatelessWidget {
  const _RetailProductRow({
    required this.product,
    required this.added,
    required this.onToggle,
  });

  final CatalogProduct product;
  final bool added;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Container(
      width: double.infinity,
      padding: r.screenInsets(top: r.rh(12), bottom: r.rh(12)),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(r.rw(14)),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Container(
            width: r.rw(52),
            height: r.rw(52),
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: BorderRadius.circular(r.rw(10)),
            ),
            child: Icon(
              Icons.image_outlined,
              size: r.sp(22),
              color: AppColors.textMuted,
            ),
          ),
          HGapPx(12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  product.name,
                  style: GoogleFonts.inter(
                    fontSize: r.sp(14.5),
                    fontWeight: FontWeight.w700,
                    color: AppColors.vendorDark,
                  ),
                ),
                VGapPx(4),
                Text(
                  'MRP ₹${product.mrpRupees}',
                  style: GoogleFonts.inter(
                    fontSize: r.sp(12.5),
                    fontWeight: FontWeight.w400,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          HGapPx(8),
          _AddButton(added: added, onPressed: onToggle),
        ],
      ),
    );
  }
}

class _AddButton extends StatelessWidget {
  const _AddButton({
    required this.added,
    required this.onPressed,
  });

  final bool added;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return SizedBox(
      height: r.rh(36),
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          foregroundColor: added ? Colors.white : AppColors.brandOrange,
          backgroundColor: added ? AppColors.brandOrange : Colors.transparent,
          side: const BorderSide(color: AppColors.brandOrange, width: 1.4),
          padding: EdgeInsets.symmetric(horizontal: r.rw(16)),
          minimumSize: Size(r.rw(64), r.rh(36)),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(r.rw(10)),
          ),
        ),
        child: Text(
          added ? 'Added' : 'Add',
          style: GoogleFonts.inter(
            fontSize: r.sp(13),
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

class _ServicePriceCard extends StatelessWidget {
  const _ServicePriceCard({required this.product});

  final CatalogProduct product;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        horizontal: r.rw(16),
        vertical: r.rh(16),
      ),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(r.rw(14)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  product.name,
                  style: GoogleFonts.inter(
                    fontSize: r.sp(15),
                    fontWeight: FontWeight.w700,
                    color: AppColors.vendorDark,
                  ),
                ),
                VGapPx(4),
                Text(
                  'Fixed price service',
                  style: GoogleFonts.inter(
                    fontSize: r.sp(12.5),
                    fontWeight: FontWeight.w400,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          Text(
            '₹${product.mrpRupees}',
            style: GoogleFonts.inter(
              fontSize: r.sp(16),
              fontWeight: FontWeight.w800,
              color: AppColors.vendorDark,
            ),
          ),
        ],
      ),
    );
  }
}

class _AddServiceForm extends StatelessWidget {
  const _AddServiceForm({
    required this.nameController,
    required this.priceController,
    required this.onAdd,
  });

  final TextEditingController nameController;
  final TextEditingController priceController;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          padding: EdgeInsets.all(r.rw(16)),
          child: CustomPaint(
            painter: _DashedBorderPainter(
              color: AppColors.border,
              radius: r.rw(14),
            ),
            child: Padding(
              padding: EdgeInsets.all(r.rw(14)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _LabeledMiniField(
                    label: 'SERVICE NAME',
                    controller: nameController,
                    hintText: 'e.g. Tap repair',
                  ),
                  VGapPx(12),
                  _LabeledMiniField(
                    label: '₹ PRICE',
                    controller: priceController,
                    hintText: '150',
                    keyboardType: TextInputType.number,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(6),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
        VGapPx(12),
        GestureDetector(
          onTap: onAdd,
          child: Text(
            '+ Add Another Service',
            style: GoogleFonts.inter(
              fontSize: r.sp(14),
              fontWeight: FontWeight.w700,
              color: AppColors.brandOrange,
            ),
          ),
        ),
      ],
    );
  }
}

class _LabeledMiniField extends StatelessWidget {
  const _LabeledMiniField({
    required this.label,
    required this.controller,
    this.hintText,
    this.keyboardType,
    this.inputFormatters,
  });

  final String label;
  final TextEditingController controller;
  final String? hintText;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? inputFormatters;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.inter(
            fontSize: r.sp(10),
            fontWeight: FontWeight.w700,
            color: AppColors.textMuted,
            letterSpacing: 1.0,
          ),
        ),
        VGapPx(8),
        TextField(
          controller: controller,
          keyboardType: keyboardType,
          inputFormatters: inputFormatters,
          style: GoogleFonts.inter(
            fontSize: r.sp(14),
            fontWeight: FontWeight.w600,
            color: AppColors.vendorDark,
          ),
          decoration: InputDecoration(
            hintText: hintText,
            hintStyle: GoogleFonts.inter(
              fontSize: r.sp(13),
              fontWeight: FontWeight.w400,
              color: AppColors.textMuted,
            ),
            filled: true,
            fillColor: AppColors.background,
            contentPadding: EdgeInsets.symmetric(
              horizontal: r.rw(12),
              vertical: r.rh(12),
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(r.rw(10)),
              borderSide: BorderSide.none,
            ),
          ),
        ),
      ],
    );
  }
}

class _DashedBorderPainter extends CustomPainter {
  _DashedBorderPainter({required this.color, required this.radius});

  final Color color;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.4
      ..style = PaintingStyle.stroke;

    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          Offset.zero & size,
          Radius.circular(radius),
        ),
      );

    const dashWidth = 6.0;
    const dashSpace = 4.0;
    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        final next = distance + dashWidth;
        canvas.drawPath(
          metric.extractPath(distance, next.clamp(0, metric.length)),
          paint,
        );
        distance = next + dashSpace;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedBorderPainter oldDelegate) {
    return oldDelegate.color != color || oldDelegate.radius != radius;
  }
}

class _MenuHackCard extends StatelessWidget {
  const _MenuHackCard({
    required this.uploaded,
    required this.onUpload,
  });

  final bool uploaded;
  final VoidCallback onUpload;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(r.rw(16)),
      decoration: BoxDecoration(
        color: AppColors.warningBg,
        borderRadius: BorderRadius.circular(r.rw(14)),
        border: Border.all(
          color: AppColors.brandOrange.withValues(alpha: 0.45),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'The Menu Hack',
            style: GoogleFonts.inter(
              fontSize: r.sp(16),
              fontWeight: FontWeight.w800,
              color: AppColors.vendorDark,
            ),
          ),
          VGapPx(6),
          Text(
            "Don't want to type? Upload a photo of your physical menu board.",
            style: GoogleFonts.inter(
              fontSize: r.sp(13),
              fontWeight: FontWeight.w400,
              color: AppColors.textSecondary,
              height: 1.35,
            ),
          ),
          VGapPx(14),
          SizedBox(
            width: double.infinity,
            height: r.rh(48),
            child: ElevatedButton(
              onPressed: onUpload,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.brandOrange,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(r.rw(12)),
                ),
                textStyle: GoogleFonts.inter(
                  fontSize: r.sp(14.5),
                  fontWeight: FontWeight.w700,
                ),
              ),
              child: Text(
                uploaded ? 'Menu Photo Uploaded' : 'Upload Menu Photo',
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MenuItemGrid extends StatelessWidget {
  const _MenuItemGrid({
    required this.items,
    required this.onAddTap,
  });

  final List<CatalogProduct> items;
  final VoidCallback onAddTap;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final tiles = <Widget>[
      for (final item in items) _MenuItemTile(product: item),
      _AddMenuTile(onTap: onAddTap),
    ];

    return GridView.count(
      crossAxisCount: 3,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: r.rh(12),
      crossAxisSpacing: r.rw(12),
      childAspectRatio: 0.78,
      children: tiles,
    );
  }
}

class _MenuItemTile extends StatelessWidget {
  const _MenuItemTile({required this.product});

  final CatalogProduct product;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(r.rw(12)),
        border: Border.all(color: AppColors.border),
      ),
      padding: EdgeInsets.all(r.rw(8)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Container(
              width: double.infinity,
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.circular(r.rw(8)),
              ),
              child: Icon(
                Icons.image_outlined,
                size: r.sp(22),
                color: AppColors.textMuted,
              ),
            ),
          ),
          VGapPx(8),
          Text(
            product.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.inter(
              fontSize: r.sp(12.5),
              fontWeight: FontWeight.w700,
              color: AppColors.vendorDark,
            ),
          ),
          VGapPx(2),
          Text(
            product.mrpRupees > 0 ? '₹${product.mrpRupees}' : '—',
            style: GoogleFonts.inter(
              fontSize: r.sp(12),
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _AddMenuTile extends StatelessWidget {
  const _AddMenuTile({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return GestureDetector(
      onTap: onTap,
      child: CustomPaint(
        painter: _DashedBorderPainter(
          color: AppColors.border,
          radius: r.rw(12),
        ),
        child: Container(
          decoration: BoxDecoration(
            color: AppColors.background.withValues(alpha: 0.4),
            borderRadius: BorderRadius.circular(r.rw(12)),
          ),
          alignment: Alignment.center,
          child: Icon(
            Icons.add_rounded,
            size: r.sp(28),
            color: AppColors.textMuted,
          ),
        ),
      ),
    );
  }
}

class _AdvanceBookingToggle extends StatelessWidget {
  const _AdvanceBookingToggle({
    required this.enabled,
    required this.onChanged,
  });

  final bool enabled;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Advance Table Booking',
                style: GoogleFonts.inter(
                  fontSize: r.sp(14.5),
                  fontWeight: FontWeight.w700,
                  color: AppColors.vendorDark,
                ),
              ),
              VGapPx(4),
              Text(
                'Let customers reserve ahead.',
                style: GoogleFonts.inter(
                  fontSize: r.sp(12.5),
                  fontWeight: FontWeight.w400,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
        Switch.adaptive(
          value: enabled,
          activeThumbColor: Colors.white,
          activeTrackColor: AppColors.brandOrange,
          onChanged: onChanged,
        ),
      ],
    );
  }
}

class _MissingProductBanner extends StatelessWidget {
  const _MissingProductBanner({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        key: const Key('missing_product_banner'),
        onTap: onTap,
        borderRadius: BorderRadius.circular(r.rw(16)),
        child: Ink(
          padding: EdgeInsets.all(r.rw(14)),
          decoration: BoxDecoration(
            color: AppColors.warningBg,
            borderRadius: BorderRadius.circular(r.rw(16)),
            border: Border.all(
              color: AppColors.brandOrange.withValues(alpha: 0.28),
            ),
          ),
          child: Row(
            children: [
              Container(
                width: r.rw(42),
                height: r.rw(42),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFE4CC),
                  borderRadius: BorderRadius.circular(r.rw(12)),
                ),
                child: Icon(
                  Icons.add_box_outlined,
                  size: r.sp(22),
                  color: AppColors.brandOrange,
                ),
              ),
              HGapPx(12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Can't find a product?",
                      style: GoogleFonts.inter(
                        fontSize: r.sp(14.5),
                        fontWeight: FontWeight.w800,
                        color: AppColors.vendorDark,
                      ),
                    ),
                    VGapPx(3),
                    Text(
                      'Send a request to admin to add it',
                      style: GoogleFonts.inter(
                        fontSize: r.sp(12.5),
                        fontWeight: FontWeight.w400,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                size: r.sp(22),
                color: AppColors.textMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NextButton extends StatelessWidget {
  const _NextButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return SizedBox(
      width: double.infinity,
      height: r.rh(54),
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.vendorDark,
          foregroundColor: Colors.white,
          elevation: 0,
          shadowColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(r.radiusMd),
          ),
          textStyle: GoogleFonts.inter(
            fontSize: r.sp(16),
            fontWeight: FontWeight.w700,
          ),
        ),
        child: const Text('Next'),
      ),
    );
  }
}
