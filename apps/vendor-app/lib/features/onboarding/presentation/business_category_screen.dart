import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import '../application/platform_categories_provider.dart';
import '../application/vendor_onboarding_provider.dart';
import '../domain/onboarding_steps.dart';
import '../domain/vendor_business_category.dart';
import 'catalog_setup_screen.dart';

export '../domain/vendor_business_category.dart' show BusinessCategory;

class BusinessCategoryScreen extends ConsumerStatefulWidget {
  const BusinessCategoryScreen({
    super.key,
    this.shopName = 'Sharma General Store',
  });

  final String shopName;

  @override
  ConsumerState<BusinessCategoryScreen> createState() =>
      _BusinessCategoryScreenState();
}

class _BusinessCategoryScreenState extends ConsumerState<BusinessCategoryScreen> {
  BusinessCategory? _selected;
  String? _selectedSubcategoryId;
  late final TextEditingController _fssaiController;
  late final TextEditingController _customTypeController;

  static const _fssaiLength = 14;

  bool get _isOtherSelected =>
      _selectedSubcategoryId == VendorBusinessCategories.otherId;

  @override
  void initState() {
    super.initState();
    _fssaiController = TextEditingController();
    _customTypeController = TextEditingController();
    _fssaiController.addListener(() => setState(() {}));
    _customTypeController.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _fssaiController.dispose();
    _customTypeController.dispose();
    super.dispose();
  }

  void _selectCategory(BusinessCategory category) {
    setState(() {
      if (_selected != category) {
        _selectedSubcategoryId = null;
        _customTypeController.clear();
      }
      _selected = category;
    });
  }

  void _selectSubcategory(String id) {
    setState(() {
      if (id != VendorBusinessCategories.otherId) {
        _customTypeController.clear();
      }
      _selectedSubcategoryId = id;
    });
  }

  bool get _canContinue {
    if (_selected == null || _selectedSubcategoryId == null) return false;
    if (_isOtherSelected && _customTypeController.text.trim().isEmpty) {
      return false;
    }
    if (_selected == BusinessCategory.food) {
      return _fssaiController.text.length == _fssaiLength;
    }
    return true;
  }

  Widget? _expandedContent(BusinessCategory category) {
    if (_selected != category) return null;

    final categories = ref.watch(platformCategoriesProvider).asData?.value ??
        const <VendorBusinessCategory>[];
    final options = VendorBusinessCategories.forVertical(category, categories);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'SELECT TYPE',
          style: GoogleFonts.inter(
            fontSize: context.r.sp(10.5),
            fontWeight: FontWeight.w700,
            color: AppColors.textMuted,
            letterSpacing: 1.1,
          ),
        ),
        VGapPx(10),
        _SubcategoryChips(
          options: options,
          selectedId: _selectedSubcategoryId,
          onSelected: _selectSubcategory,
        ),
        if (_isOtherSelected) ...[
          VGapPx(14),
          _LabeledTextField(
            label: 'CUSTOM TYPE',
            controller: _customTypeController,
            hintText: 'e.g. Hardware store',
            keyboardType: TextInputType.text,
            textCapitalization: TextCapitalization.words,
            maxLength: 40,
          ),
        ],
        if (category == BusinessCategory.food) ...[
          VGapPx(14),
          _LabeledTextField(
            fieldKey: const Key('fssai_license_field'),
            label: 'FSSAI LICENSE NUMBER',
            controller: _fssaiController,
            hintText: '12345678901234',
            keyboardType: TextInputType.number,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(_fssaiLength),
            ],
          ),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final categoriesAsync = ref.watch(platformCategoriesProvider);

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
                        currentStep: OnboardingSteps.businessCategory,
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
                        'What do you sell?',
                        style: GoogleFonts.inter(
                          fontSize: r.sp(26),
                          fontWeight: FontWeight.w800,
                          color: AppColors.vendorDark,
                          height: 1.2,
                          letterSpacing: -0.4,
                        ),
                      ),
                      VGapPx(24),
                      if (categoriesAsync.isLoading)
                        const Padding(
                          padding: EdgeInsets.only(bottom: 16),
                          child: Center(child: CircularProgressIndicator()),
                        )
                      else if (categoriesAsync.hasError)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Could not load categories. Retry to continue.',
                                style: GoogleFonts.inter(
                                  fontSize: r.sp(13),
                                  color: AppColors.textSecondary,
                                ),
                              ),
                              TextButton(
                                onPressed: () =>
                                    ref.invalidate(platformCategoriesProvider),
                                child: const Text('Retry'),
                              ),
                            ],
                          ),
                        ),
                      _CategoryCard(
                        title: 'Retail & Kirana',
                        subtitle: 'Groceries, Medicines, Hardware',
                        selected: _selected == BusinessCategory.retail,
                        onTap: () => _selectCategory(BusinessCategory.retail),
                        child: _expandedContent(BusinessCategory.retail),
                      ),
                      VGapPx(12),
                      _CategoryCard(
                        title: 'Food & Dining',
                        subtitle: 'Restaurants, Bakeries, Dhabas',
                        selected: _selected == BusinessCategory.food,
                        onTap: () => _selectCategory(BusinessCategory.food),
                        child: _expandedContent(BusinessCategory.food),
                      ),
                      VGapPx(12),
                      _CategoryCard(
                        title: 'Urban Services',
                        subtitle: 'Salons, Plumbers, Tailors',
                        selected: _selected == BusinessCategory.services,
                        onTap: () => _selectCategory(BusinessCategory.services),
                        child: _expandedContent(BusinessCategory.services),
                      ),
                      VGapPx(24),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: r.screenPadding,
                child: _NextButton(
                  enabled: _canContinue,
                  onPressed: () {
                    final vertical = _selected;
                    final subcategoryId = _selectedSubcategoryId;
                    if (vertical == null || subcategoryId == null) return;
                    ref.read(vendorOnboardingDraftProvider.notifier).update(
                          (draft) => draft.copyWith(
                            shopName: widget.shopName,
                            vertical: vertical,
                            categoryId: subcategoryId,
                            customCategoryLabel: _isOtherSelected
                                ? _customTypeController.text.trim()
                                : null,
                            fssaiLicense: vertical == BusinessCategory.food
                                ? _fssaiController.text.trim()
                                : null,
                          ),
                        );
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => CatalogSetupScreen(
                          vertical: vertical,
                          categoryId: subcategoryId,
                          shopName: widget.shopName,
                          customTypeLabel: _isOtherSelected
                              ? _customTypeController.text.trim()
                              : null,
                        ),
                      ),
                    );
                  },
                ),
              ),
              VGapPx(24),
            ],
          ),
        ),
      ),
    );
  }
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

class _CategoryCard extends StatelessWidget {
  const _CategoryCard({
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
    this.child,
  });

  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        width: double.infinity,
        padding: EdgeInsets.fromLTRB(r.rw(16), r.rh(16), r.rw(14), r.rh(16)),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(r.rw(14)),
          border: Border.all(
            color: selected ? AppColors.brandOrange : AppColors.border,
            width: selected ? 1.8 : 1.2,
          ),
          boxShadow: [
            BoxShadow(
              color: AppColors.vendorDark.withValues(alpha: selected ? 0.06 : 0.03),
              blurRadius: selected ? 14 : 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: GoogleFonts.inter(
                          fontSize: r.sp(16),
                          fontWeight: FontWeight.w700,
                          color: AppColors.vendorDark,
                        ),
                      ),
                      VGapPx(4),
                      Text(
                        subtitle,
                        style: GoogleFonts.inter(
                          fontSize: r.sp(13),
                          fontWeight: FontWeight.w400,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                if (selected)
                  Container(
                    width: r.rw(22),
                    height: r.rw(22),
                    decoration: const BoxDecoration(
                      color: AppColors.brandOrange,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.check_rounded,
                      size: r.sp(14),
                      color: Colors.white,
                    ),
                  ),
              ],
            ),
            if (child != null) ...[
              VGapPx(14),
              child!,
            ],
          ],
        ),
      ),
    );
  }
}

class _SubcategoryChips extends StatelessWidget {
  const _SubcategoryChips({
    required this.options,
    required this.selectedId,
    required this.onSelected,
  });

  final List<VendorBusinessCategory> options;
  final String? selectedId;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Wrap(
      spacing: r.rw(8),
      runSpacing: r.rh(8),
      children: [
        for (final option in options)
          _SubcategoryChip(
            label: option.label,
            selected: selectedId == option.id,
            onTap: () => onSelected(option.id),
          ),
      ],
    );
  }
}

class _SubcategoryChip extends StatelessWidget {
  const _SubcategoryChip({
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
            horizontal: r.rw(12),
            vertical: r.rh(8),
          ),
          decoration: BoxDecoration(
            color: selected ? AppColors.warningBg : AppColors.background,
            borderRadius: BorderRadius.circular(r.rw(20)),
            border: Border.all(
              color: selected ? AppColors.brandOrange : AppColors.border,
              width: selected ? 1.4 : 1,
            ),
          ),
          child: Text(
            label,
            style: GoogleFonts.inter(
              fontSize: r.sp(12.5),
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              color: selected ? AppColors.brandOrange : AppColors.vendorDark,
            ),
          ),
        ),
      ),
    );
  }
}

class _LabeledTextField extends StatelessWidget {
  const _LabeledTextField({
    required this.label,
    required this.controller,
    this.fieldKey,
    this.hintText,
    this.keyboardType,
    this.textCapitalization = TextCapitalization.none,
    this.inputFormatters,
    this.maxLength,
  });

  final String label;
  final TextEditingController controller;
  final Key? fieldKey;
  final String? hintText;
  final TextInputType? keyboardType;
  final TextCapitalization textCapitalization;
  final List<TextInputFormatter>? inputFormatters;
  final int? maxLength;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.inter(
            fontSize: r.sp(10.5),
            fontWeight: FontWeight.w700,
            color: AppColors.textMuted,
            letterSpacing: 1.1,
          ),
        ),
        VGapPx(8),
        TextField(
          key: fieldKey,
          controller: controller,
          keyboardType: keyboardType,
          textCapitalization: textCapitalization,
          maxLength: maxLength,
          style: GoogleFonts.inter(
            fontSize: r.sp(14.5),
            fontWeight: FontWeight.w600,
            color: AppColors.vendorDark,
          ),
          inputFormatters: inputFormatters,
          decoration: InputDecoration(
            hintText: hintText,
            hintStyle: GoogleFonts.inter(
              fontSize: r.sp(14),
              fontWeight: FontWeight.w500,
              color: AppColors.textMuted,
            ),
            counterText: '',
            filled: true,
            fillColor: AppColors.warningBg,
            contentPadding: EdgeInsets.symmetric(
              horizontal: r.rw(14),
              vertical: r.rh(14),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(r.rw(10)),
              borderSide: BorderSide(
                color: AppColors.brandOrange.withValues(alpha: 0.28),
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(r.rw(10)),
              borderSide: const BorderSide(
                color: AppColors.brandOrange,
                width: 1.4,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _NextButton extends StatelessWidget {
  const _NextButton({
    required this.enabled,
    required this.onPressed,
  });

  final bool enabled;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return SizedBox(
      width: double.infinity,
      height: r.rh(54),
      child: ElevatedButton(
        onPressed: enabled ? onPressed : null,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.vendorDark,
          disabledBackgroundColor: AppColors.vendorDark.withValues(alpha: 0.45),
          foregroundColor: Colors.white,
          disabledForegroundColor: Colors.white.withValues(alpha: 0.6),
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
