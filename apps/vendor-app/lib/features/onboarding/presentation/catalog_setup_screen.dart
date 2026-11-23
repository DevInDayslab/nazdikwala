import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/config/app_config.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_url_resolver.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import '../../catalog/data/vendor_integrations_repository.dart';
import '../../integrations/billing_baba/data/billing_baba_integration_repository.dart';
import '../../integrations/billing_baba/presentation/billing_baba_catalog_import_dialog.dart';
import '../../integrations/billing_baba/presentation/billing_baba_integration_screen.dart';
import '../../catalog/application/catalog_provider.dart';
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
    this.initialCatalog,
  });

  final BusinessCategory vertical;
  final String categoryId;
  final String shopName;
  final String? customTypeLabel;
  final CategoryCatalog? initialCatalog;

  @override
  ConsumerState<CatalogSetupScreen> createState() => _CatalogSetupScreenState();
}

class _CatalogSetupScreenState extends ConsumerState<CatalogSetupScreen> {
  late CategoryCatalog _catalog;
  final List<CatalogProduct> _customProducts = [];
  final Map<String, OnboardingCatalogItem> _customPayloads = {};

  // Retail
  late final TextEditingController _searchController;
  late String _selectedFilter;
  final Set<String> _addedProductIds = {};
  final Map<String, int> _sellingPrices = {};
  bool _billingBabaConnected = false;

  // Services
  late final TextEditingController _serviceNameController;
  late final TextEditingController _servicePriceController;
  final List<_CustomServiceEntry> _customServices = [];

  // Food
  bool _advanceTableBooking = true;
  bool _menuPhotoUploaded = false;
  bool _loadingMaster = false;
  String? _masterError;

  String get _defaultSearchHint => switch (widget.vertical) {
        BusinessCategory.retail => 'Search your items',
        BusinessCategory.food => 'Search menu item',
        BusinessCategory.services => 'Search service',
      };

  @override
  void initState() {
    super.initState();
    _catalog = widget.initialCatalog ??
        CategoryCatalog.empty(
          isService: widget.vertical == BusinessCategory.services,
          searchHint: _defaultSearchHint,
        );
    _selectedFilter = _catalog.filters.first;
    _searchController = TextEditingController();
    _searchController.addListener(() => setState(() {}));
    _serviceNameController = TextEditingController();
    _servicePriceController = TextEditingController();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(_loadMasterCatalog());
    });
  }

  Future<void> _loadMasterCatalog() async {
    if (!AppConfig.useApi) return;
    setState(() {
      _loadingMaster = true;
      _masterError = null;
    });
    try {
      final result = await ref.read(catalogRepositoryProvider).listMaster(
            categorySlug: widget.categoryId,
          );
      if (!mounted) return;
      final filters = [
        'All',
        ...result.filters.where((filter) => filter != 'All'),
      ];
      setState(() {
        _loadingMaster = false;
        _catalog = CategoryCatalog(
          filters: filters.isEmpty ? const ['All'] : filters,
          searchHint: _defaultSearchHint,
          isService: widget.vertical == BusinessCategory.services,
          products: [
            for (final hit in result.items)
              CatalogProduct(
                id: hit.id,
                name: hit.name,
                mrpRupees: ((hit.suggestedMrpMinor ?? 0) / 100).round(),
                filterId: hit.section ?? 'All',
                masterProductId: hit.id,
                imageUrl: hit.imageUrl,
                quantityLabel: hit.quantityLabel,
                isVeg: hit.isVeg,
              ),
          ],
        );
        _selectedFilter = _catalog.filters.first;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loadingMaster = false;
        _masterError = error is ApiException
            ? error.message
            : 'Could not load master catalogue.';
      });
    }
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

    await Navigator.of(context).push<void>(
      MaterialPageRoute(builder: (_) => const BillingBabaIntegrationScreen()),
    );

    try {
      final status =
          await ref.read(billingBabaIntegrationRepositoryProvider).getStatus();
      if (!mounted) return;
      setState(() => _billingBabaConnected = status.connected);
      if (status.connected) {
        final repo = ref.read(billingBabaIntegrationRepositoryProvider);
        await showBillingBabaCatalogImportFlow(
          context,
          repo,
          autoImportAll: true,
        );
        if (!mounted) return;
        ref.invalidate(catalogProvider);
      }
    } on ApiException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.message)),
      );
    }
  }

  String get _categoryEyebrow =>
      VendorBusinessCategories.verticalEyebrow(widget.vertical);

  List<CatalogProduct> get _allProducts => [
        ..._catalog.products,
        ..._customProducts,
      ];

  List<CatalogProduct> get _filteredRetailProducts {
    final query = _searchController.text.trim().toLowerCase();
    return _allProducts.where((product) {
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

  int _sellingPriceFor(String id, int mrpRupees) {
    return _sellingPrices[id] ?? (mrpRupees > 0 ? mrpRupees : 0);
  }

  void _setSellingPrice(String id, int mrpRupees, int value) {
    final max = mrpRupees > 0 ? mrpRupees : 10000000;
    final min = mrpRupees > 0 ? 1 : 0;
    setState(() => _sellingPrices[id] = value.clamp(min, max));
  }

  OnboardingCatalogItem _itemFor(
    CatalogProduct product, {
    bool isService = false,
  }) {
    final selling = _sellingPriceFor(product.id, product.mrpRupees);
    return OnboardingCatalogItem(
      name: product.name,
      priceRupees: selling,
      mrpRupees: product.mrpRupees > 0 ? product.mrpRupees : selling,
      isService: isService,
      masterProductId: product.masterProductId,
      sectionName: product.filterId == 'All' ? null : product.filterId,
      imageUrl: product.imageUrl,
      isVeg: product.isVeg,
      quantityLabel: product.quantityLabel,
    );
  }

  void _addCustomService() {
    final name = _serviceNameController.text.trim();
    final price = int.tryParse(_servicePriceController.text.trim());
    if (name.isEmpty || price == null || price <= 0) return;
    setState(() {
      _customServices.add(
        _CustomServiceEntry(
          id: 'service-custom-${DateTime.now().microsecondsSinceEpoch}',
          name: name,
          mrpRupees: price,
        ),
      );
      _serviceNameController.clear();
      _servicePriceController.clear();
    });
  }

  Future<void> _openCustomItem() async {
    final item = await Navigator.of(context).push<OnboardingCatalogItem>(
      MaterialPageRoute(
        builder: (_) => ProductRequestScreen(
          categorySlug: widget.categoryId,
          isDish: widget.vertical == BusinessCategory.food,
          defaultSection: _selectedFilter == 'All' ? null : _selectedFilter,
        ),
      ),
    );
    if (!mounted || item == null) return;
    final id = 'custom-${DateTime.now().microsecondsSinceEpoch}';
    final section = item.sectionName ??
        (_selectedFilter == 'All' ? 'Custom' : _selectedFilter);
    setState(() {
      if (!_catalog.filters.contains(section) && section != 'All') {
        _catalog = CategoryCatalog(
          filters: [..._catalog.filters, section],
          products: _catalog.products,
          searchHint: _catalog.searchHint,
          isService: _catalog.isService,
        );
      }
      _customProducts.add(
        CatalogProduct(
          id: id,
          name: item.name,
          mrpRupees: item.mrpRupees,
          filterId: section,
          imageUrl: item.imageUrl,
          isVeg: item.isVeg,
          quantityLabel: item.quantityLabel,
          isCustom: true,
        ),
      );
      _customPayloads[id] = item;
      _addedProductIds.add(id);
      _sellingPrices[id] = item.priceRupees;
    });
  }

  Future<void> _addCategory() async {
    final name = await showDialog<String>(
      context: context,
      builder: (context) => const _CategoryNameDialog(),
    );
    if (!mounted || name == null || name.isEmpty) return;
    if (_catalog.filters.contains(name)) {
      setState(() => _selectedFilter = name);
      return;
    }
    setState(() {
      _catalog = CategoryCatalog(
        filters: [..._catalog.filters, name],
        products: _catalog.products,
        searchHint: _catalog.searchHint,
        isService: _catalog.isService,
      );
      _selectedFilter = name;
    });
  }

  List<OnboardingCatalogItem> _collectSelectedCatalogItems() {
    switch (widget.vertical) {
      case BusinessCategory.retail:
        return [
          for (final product in _allProducts)
            if (_addedProductIds.contains(product.id))
              _customPayloads[product.id] ?? _itemFor(product),
        ];
      case BusinessCategory.services:
        return [
          for (final product in _catalog.products)
            _itemFor(product, isService: true),
          for (final custom in _customServices)
            _itemFor(
              CatalogProduct(
                id: custom.id,
                name: custom.name,
                mrpRupees: custom.mrpRupees,
                filterId: 'All',
              ),
              isService: true,
            ),
        ];
      case BusinessCategory.food:
        return [
          for (final product in _allProducts)
            if (_addedProductIds.contains(product.id))
              _customPayloads[product.id] ?? _itemFor(product),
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
                      VGapPx(8),
                      Text(
                        'Add products to your catalog so you can start billing faster.',
                        style: GoogleFonts.inter(
                          fontSize: r.sp(14),
                          fontWeight: FontWeight.w400,
                          color: AppColors.textSecondary,
                          height: 1.35,
                        ),
                      ),
                      VGapPx(20),
                      if (_loadingMaster)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 24),
                          child: Center(child: CircularProgressIndicator()),
                        )
                      else if (_masterError != null)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _masterError!,
                                style: GoogleFonts.inter(
                                  fontSize: r.sp(13),
                                  color: AppColors.textSecondary,
                                ),
                              ),
                              TextButton(
                                onPressed: () => unawaited(_loadMasterCatalog()),
                                child: const Text('Retry'),
                              ),
                            ],
                          ),
                        ),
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
            unawaited(_openCustomItem());
          },
        ),
        VGapPx(10),
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: _addCategory,
                child: const Text('Add category'),
              ),
            ),
            HGapPx(10),
            Expanded(
              child: OutlinedButton(
                onPressed: () => unawaited(_openCustomItem()),
                child: const Text('Add item'),
              ),
            ),
          ],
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
              sellingPrice: _sellingPriceFor(
                products[i].id,
                products[i].mrpRupees,
              ),
              onSellingChanged: (value) => _setSellingPrice(
                products[i].id,
                products[i].mrpRupees,
                value,
              ),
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
          _ServicePriceCard(
            product: _catalog.products[i],
            sellingPrice: _sellingPriceFor(
              _catalog.products[i].id,
              _catalog.products[i].mrpRupees,
            ),
            onSellingChanged: (value) => _setSellingPrice(
              _catalog.products[i].id,
              _catalog.products[i].mrpRupees,
              value,
            ),
          ),
        ],
        for (final custom in _customServices) ...[
          VGapPx(10),
          _ServicePriceCard(
            product: CatalogProduct(
              id: custom.id,
              name: custom.name,
              mrpRupees: custom.mrpRupees,
              filterId: 'All',
            ),
            sellingPrice: _sellingPriceFor(custom.id, custom.mrpRupees),
            onSellingChanged: (value) => _setSellingPrice(
              custom.id,
              custom.mrpRupees,
              value,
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
    final menuItems = _filteredRetailProducts;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _MenuHackCard(
          uploaded: _menuPhotoUploaded,
          onUpload: () => setState(() => _menuPhotoUploaded = true),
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
          onTap: () => unawaited(_openCustomItem()),
        ),
        VGapPx(10),
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: _addCategory,
                child: const Text('Add category'),
              ),
            ),
            HGapPx(10),
            Expanded(
              child: OutlinedButton(
                onPressed: () => unawaited(_openCustomItem()),
                child: const Text('Add item'),
              ),
            ),
          ],
        ),
        VGapPx(16),
        for (var i = 0; i < menuItems.length; i++) ...[
          if (i > 0) VGapPx(10),
          _RetailProductRow(
            product: menuItems[i],
            sellingPrice: _sellingPriceFor(
              menuItems[i].id,
              menuItems[i].mrpRupees,
            ),
            onSellingChanged: (value) => _setSellingPrice(
              menuItems[i].id,
              menuItems[i].mrpRupees,
              value,
            ),
            added: _addedProductIds.contains(menuItems[i].id),
            onToggle: () => _toggleProduct(menuItems[i].id),
          ),
        ],
        VGapPx(20),
        _AdvanceBookingToggle(
          enabled: _advanceTableBooking,
          onChanged: (value) => setState(() => _advanceTableBooking = value),
        ),
      ],
    );
  }
}

class _CategoryNameDialog extends StatefulWidget {
  const _CategoryNameDialog();

  @override
  State<_CategoryNameDialog> createState() => _CategoryNameDialogState();
}

class _CategoryNameDialogState extends State<_CategoryNameDialog> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    Navigator.pop(context, _controller.text.trim());
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Add category'),
      content: TextField(
        key: const Key('catalog_setup_category_name_field'),
        controller: _controller,
        autofocus: true,
        decoration: const InputDecoration(hintText: 'e.g. Breakfast'),
        onSubmitted: (_) => _submit(),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: _submit,
          child: const Text('Add'),
        ),
      ],
    );
  }
}

class _CustomServiceEntry {
  const _CustomServiceEntry({
    required this.id,
    required this.name,
    required this.mrpRupees,
  });

  final String id;
  final String name;
  final int mrpRupees;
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

class _CatalogThumb extends StatelessWidget {
  const _CatalogThumb({this.imageUrl});

  final String? imageUrl;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final resolved = ApiUrlResolver.resolve(imageUrl);
    if (resolved == null) {
      return Icon(
        Icons.image_outlined,
        size: r.sp(22),
        color: AppColors.textMuted,
      );
    }
    if (resolved.startsWith('assets/')) {
      return Image.asset(resolved, fit: BoxFit.cover);
    }
    return Image.network(
      resolved,
      fit: BoxFit.cover,
      errorBuilder: (_, _, _) => Icon(
        Icons.image_outlined,
        size: r.sp(22),
        color: AppColors.textMuted,
      ),
    );
  }
}

class _RetailProductRow extends StatelessWidget {
  const _RetailProductRow({
    required this.product,
    required this.sellingPrice,
    required this.onSellingChanged,
    this.added = false,
    this.onToggle,
  });

  final CatalogProduct product;
  final int sellingPrice;
  final ValueChanged<int> onSellingChanged;
  final bool added;
  final VoidCallback? onToggle;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        horizontal: r.rw(12),
        vertical: r.rh(12),
      ),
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
            clipBehavior: Clip.antiAlias,
            child: _CatalogThumb(imageUrl: product.imageUrl),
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
                VGapPx(8),
                _MrpSellingBlock(
                  productId: product.id,
                  mrpRupees: product.mrpRupees,
                  sellingPrice: sellingPrice,
                  onSellingChanged: onSellingChanged,
                ),
              ],
            ),
          ),
          if (onToggle != null) ...[
            HGapPx(8),
            _AddButton(added: added, onPressed: onToggle!),
          ],
        ],
      ),
    );
  }
}

class _MrpSellingBlock extends StatelessWidget {
  const _MrpSellingBlock({
    required this.productId,
    required this.mrpRupees,
    required this.sellingPrice,
    required this.onSellingChanged,
  });

  final String productId;
  final int mrpRupees;
  final int sellingPrice;
  final ValueChanged<int> onSellingChanged;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final mrpLabel = mrpRupees > 0 ? '₹$mrpRupees' : '—';

    return Row(
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'MRP',
              style: GoogleFonts.inter(
                fontSize: r.sp(10),
                fontWeight: FontWeight.w500,
                color: AppColors.textMuted,
              ),
            ),
            VGapPx(4),
            Text(
              mrpLabel,
              style: GoogleFonts.inter(
                fontSize: r.sp(14),
                fontWeight: FontWeight.w800,
                color: AppColors.vendorDark,
              ),
            ),
          ],
        ),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: r.rw(10)),
          child: Container(
            width: 1,
            height: r.rh(28),
            color: AppColors.border,
          ),
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Selling Price',
                style: GoogleFonts.inter(
                  fontSize: r.sp(10),
                  fontWeight: FontWeight.w500,
                  color: AppColors.textMuted,
                ),
              ),
              VGapPx(4),
              _SellingPriceStepper(
                productId: productId,
                value: sellingPrice,
                max: mrpRupees,
                onChanged: onSellingChanged,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SellingPriceStepper extends StatefulWidget {
  const _SellingPriceStepper({
    required this.productId,
    required this.value,
    required this.max,
    required this.onChanged,
  });

  final String productId;
  final int value;
  final int max;
  final ValueChanged<int> onChanged;

  @override
  State<_SellingPriceStepper> createState() => _SellingPriceStepperState();
}

class _SellingPriceStepperState extends State<_SellingPriceStepper> {
  late final TextEditingController _controller;
  late final FocusNode _focusNode;
  bool _editing = false;

  int get _max => widget.max > 0 ? widget.max : 10000000;
  int get _min => widget.max > 0 ? 1 : 0;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: '${widget.value}');
    _focusNode = FocusNode()..addListener(_onFocusChange);
  }

  @override
  void didUpdateWidget(covariant _SellingPriceStepper oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_editing && oldWidget.value != widget.value) {
      _controller.text = '${widget.value}';
    }
  }

  @override
  void dispose() {
    _focusNode
      ..removeListener(_onFocusChange)
      ..dispose();
    _controller.dispose();
    super.dispose();
  }

  void _onFocusChange() {
    if (!_focusNode.hasFocus && _editing) {
      _commitTypedValue();
      setState(() => _editing = false);
    }
  }

  void _startEditing() {
    _controller.text = '${widget.value}';
    setState(() => _editing = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focusNode.requestFocus();
    });
  }

  void _commitTypedValue() {
    final parsed = int.tryParse(_controller.text.trim());
    final next = (parsed ?? widget.value).clamp(_min, _max);
    _controller.text = '$next';
    if (next != widget.value) widget.onChanged(next);
  }

  void _step(int delta) {
    if (_editing) {
      _commitTypedValue();
      setState(() => _editing = false);
      _focusNode.unfocus();
    }
    widget.onChanged((widget.value + delta).clamp(_min, _max));
  }

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final canDecrement = widget.value > _min;
    final canIncrement = widget.value < _max;

    return Container(
      height: r.rh(32),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(r.rw(8)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _StepperIconButton(
            key: Key('selling_minus_${widget.productId}'),
            icon: Icons.remove,
            enabled: canDecrement,
            onPressed: () => _step(-1),
          ),
          ConstrainedBox(
            constraints: BoxConstraints(minWidth: r.rw(40), maxWidth: r.rw(64)),
            child: _editing
                ? TextField(
                    key: Key('selling_amount_${widget.productId}'),
                    controller: _controller,
                    focusNode: _focusNode,
                    keyboardType: TextInputType.number,
                    autofocus: true,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(8),
                    ],
                    textAlign: TextAlign.center,
                    style: GoogleFonts.inter(
                      fontSize: r.sp(13),
                      fontWeight: FontWeight.w800,
                      color: AppColors.vendorDark,
                    ),
                    decoration: const InputDecoration(
                      isDense: true,
                      border: InputBorder.none,
                      contentPadding: EdgeInsets.zero,
                      prefixText: '₹',
                    ),
                    onSubmitted: (_) => _focusNode.unfocus(),
                  )
                : GestureDetector(
                    onTap: _startEditing,
                    child: Text(
                      '₹${widget.value}',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.inter(
                        fontSize: r.sp(13),
                        fontWeight: FontWeight.w800,
                        color: AppColors.vendorDark,
                      ),
                    ),
                  ),
          ),
          _StepperIconButton(
            key: Key('selling_plus_${widget.productId}'),
            icon: Icons.add,
            enabled: canIncrement,
            onPressed: () => _step(1),
          ),
        ],
      ),
    );
  }
}

class _StepperIconButton extends StatelessWidget {
  const _StepperIconButton({
    super.key,
    required this.icon,
    required this.enabled,
    required this.onPressed,
  });

  final IconData icon;
  final bool enabled;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return SizedBox(
      width: r.rw(28),
      height: r.rh(32),
      child: IconButton(
        onPressed: enabled ? onPressed : null,
        padding: EdgeInsets.zero,
        constraints: BoxConstraints.tightFor(width: r.rw(28), height: r.rh(32)),
        visualDensity: VisualDensity.compact,
        icon: Icon(
          icon,
          size: r.sp(16),
          color: enabled ? AppColors.vendorDark : AppColors.textMuted,
        ),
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
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          foregroundColor: Colors.white,
          backgroundColor: AppColors.brandOrange,
          elevation: 0,
          shadowColor: Colors.transparent,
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
  const _ServicePriceCard({
    required this.product,
    required this.sellingPrice,
    required this.onSellingChanged,
  });

  final CatalogProduct product;
  final int sellingPrice;
  final ValueChanged<int> onSellingChanged;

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
          VGapPx(10),
          _MrpSellingBlock(
            productId: product.id,
            mrpRupees: product.mrpRupees,
            sellingPrice: sellingPrice,
            onSellingChanged: onSellingChanged,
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
                      'Add it with a photo, MRP, and selling price.',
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
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text('Next'),
            HGapPx(4),
            Icon(Icons.chevron_right_rounded, size: r.sp(22)),
          ],
        ),
      ),
    );
  }
}
