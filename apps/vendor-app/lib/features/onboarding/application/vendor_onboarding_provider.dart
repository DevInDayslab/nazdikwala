import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../domain/vendor_business_category.dart';
import '../../store/domain/operating_hours.dart';

/// Product or menu item chosen during onboarding catalog setup.
class OnboardingCatalogItem {
  const OnboardingCatalogItem({
    required this.name,
    required this.priceRupees,
    int? mrpRupees,
    this.isService = false,
    this.masterProductId,
    this.sectionName,
    this.imageUrl,
    this.isVeg,
    this.quantityLabel,
  }) : mrpRupees = mrpRupees ?? priceRupees;

  final String name;
  final int priceRupees;
  final int mrpRupees;
  final bool isService;
  final String? masterProductId;
  final String? sectionName;
  final String? imageUrl;
  final bool? isVeg;
  final String? quantityLabel;

  Map<String, dynamic> toProductCreateBody() {
    return {
      'name': name,
      'priceMinor': priceRupees * 100,
      'mrpMinor': mrpRupees * 100,
      'isAvailable': true,
      'masterProductId': ?masterProductId,
      if (sectionName != null && sectionName!.isNotEmpty)
        'sectionName': sectionName,
      'imageUrl': ?imageUrl,
      'isVeg': ?isVeg,
      if (quantityLabel != null && quantityLabel!.isNotEmpty)
        'quantityLabel': quantityLabel,
    };
  }

  Map<String, dynamic> toServiceCreateBody() {
    return {
      'name': name,
      'priceMinor': priceRupees * 100,
      'isAvailable': true,
      'masterProductId': ?masterProductId,
      if (sectionName != null && sectionName!.isNotEmpty)
        'sectionName': sectionName,
      'imageUrl': ?imageUrl,
    };
  }
}

class VendorOnboardingDraft {
  const VendorOnboardingDraft({
    this.shopName,
    this.coverImagePath,
    this.profileImagePath,
    this.vertical,
    this.categoryId,
    this.customCategoryLabel,
    this.fssaiLicense,
    this.supportsDelivery = true,
    this.deliveryFee = 0,
    this.supportsBooking = false,
    this.upiId,
    this.upiQrPath,
    this.operatingHours,
    this.selectedCatalogItems = const [],
  });

  final String? shopName;
  final String? coverImagePath;
  final String? profileImagePath;
  final BusinessCategory? vertical;
  final String? categoryId;
  final String? customCategoryLabel;
  final String? fssaiLicense;
  final bool supportsDelivery;
  final double deliveryFee;
  final bool supportsBooking;
  final String? upiId;
  final String? upiQrPath;
  final OperatingHoursConfig? operatingHours;
  final List<OnboardingCatalogItem> selectedCatalogItems;

  VendorOnboardingDraft copyWith({
    String? shopName,
    String? coverImagePath,
    String? profileImagePath,
    BusinessCategory? vertical,
    String? categoryId,
    String? customCategoryLabel,
    String? fssaiLicense,
    bool? supportsDelivery,
    double? deliveryFee,
    bool? supportsBooking,
    String? upiId,
    String? upiQrPath,
    bool clearUpiQrPath = false,
    OperatingHoursConfig? operatingHours,
    List<OnboardingCatalogItem>? selectedCatalogItems,
  }) {
    return VendorOnboardingDraft(
      shopName: shopName ?? this.shopName,
      coverImagePath: coverImagePath ?? this.coverImagePath,
      profileImagePath: profileImagePath ?? this.profileImagePath,
      vertical: vertical ?? this.vertical,
      categoryId: categoryId ?? this.categoryId,
      customCategoryLabel: customCategoryLabel ?? this.customCategoryLabel,
      fssaiLicense: fssaiLicense ?? this.fssaiLicense,
      supportsDelivery: supportsDelivery ?? this.supportsDelivery,
      deliveryFee: deliveryFee ?? this.deliveryFee,
      supportsBooking: supportsBooking ?? this.supportsBooking,
      upiId: upiId ?? this.upiId,
      upiQrPath: clearUpiQrPath ? null : (upiQrPath ?? this.upiQrPath),
      operatingHours: operatingHours ?? this.operatingHours,
      selectedCatalogItems: selectedCatalogItems ?? this.selectedCatalogItems,
    );
  }
}

class VendorOnboardingRepository {
  VendorOnboardingRepository(this._apiClient);

  final ApiClient _apiClient;

  Future<Map<String, dynamic>> createVendor(Map<String, dynamic> body) {
    return _apiClient.postJson('/v1/vendors', body: body);
  }
}

final vendorOnboardingRepositoryProvider = Provider<VendorOnboardingRepository>(
  (ref) => VendorOnboardingRepository(ref.watch(apiClientProvider)),
);

class VendorOnboardingDraftNotifier extends Notifier<VendorOnboardingDraft> {
  @override
  VendorOnboardingDraft build() => const VendorOnboardingDraft();

  void update(VendorOnboardingDraft Function(VendorOnboardingDraft) updater) {
    state = updater(state);
  }
}

final vendorOnboardingDraftProvider =
    NotifierProvider<VendorOnboardingDraftNotifier, VendorOnboardingDraft>(
  VendorOnboardingDraftNotifier.new,
);
