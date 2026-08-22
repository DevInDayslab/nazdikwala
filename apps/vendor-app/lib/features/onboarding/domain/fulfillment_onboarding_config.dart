import 'vendor_business_category.dart';

/// Primary operating choice on Step 5 (fulfillment / service location).
enum OperatingModeOption { primary, secondary }

/// Category-aware copy and defaults for the fulfillment & payment step.
class FulfillmentOnboardingConfig {
  const FulfillmentOnboardingConfig({
    required this.isService,
    required this.modeSectionLabel,
    required this.primaryModeLabel,
    required this.secondaryModeLabel,
    required this.defaultMode,
    required this.feeLabel,
    required this.defaultFeeRupees,
    required this.launchCtaLabel,
    required this.showsFeeForPrimaryMode,
    required this.showsFeeForSecondaryMode,
  });

  final bool isService;
  final String modeSectionLabel;
  final String primaryModeLabel;
  final String secondaryModeLabel;
  final OperatingModeOption defaultMode;
  final String feeLabel;
  final int defaultFeeRupees;
  final String launchCtaLabel;
  final bool showsFeeForPrimaryMode;
  final bool showsFeeForSecondaryMode;

  bool showsFeeFor(OperatingModeOption mode) {
    return mode == OperatingModeOption.primary
        ? showsFeeForPrimaryMode
        : showsFeeForSecondaryMode;
  }

  /// Service categories where the customer usually comes to the provider
  /// (salon, tailor shop). Everything else in services defaults to on-site visit.
  static const _customerComesCategoryIds = {
    'salons-grooming',
    'tailoring-alterations',
  };

  static FulfillmentOnboardingConfig forCategory({
    required BusinessCategory vertical,
    required String categoryId,
  }) {
    final category = VendorBusinessCategories.byId(categoryId);
    final isService = vertical == BusinessCategory.services ||
        category?.kind == VendorCategoryKind.serviceProvider;

    if (isService) {
      final customerComes =
          _customerComesCategoryIds.contains(categoryId);
      return FulfillmentOnboardingConfig(
        isService: true,
        modeSectionLabel: 'SERVICE LOCATION',
        primaryModeLabel: 'Visit Customer Location',
        secondaryModeLabel: 'At my Workshop / Office',
        defaultMode: customerComes
            ? OperatingModeOption.secondary
            : OperatingModeOption.primary,
        feeLabel: 'Visiting / Travel Charge (₹)',
        defaultFeeRupees: 49,
        launchCtaLabel: 'Start Accepting Bookings',
        showsFeeForPrimaryMode: true,
        showsFeeForSecondaryMode: false,
      );
    }

    return const FulfillmentOnboardingConfig(
      isService: false,
      modeSectionLabel: 'DELIVERY MODE',
      primaryModeLabel: 'Deliver via my staff',
      secondaryModeLabel: 'Self-Pickup Only',
      defaultMode: OperatingModeOption.primary,
      feeLabel: 'Delivery Charge per order (₹)',
      defaultFeeRupees: 20,
      launchCtaLabel: 'Launch My Store',
      showsFeeForPrimaryMode: true,
      showsFeeForSecondaryMode: false,
    );
  }
}
