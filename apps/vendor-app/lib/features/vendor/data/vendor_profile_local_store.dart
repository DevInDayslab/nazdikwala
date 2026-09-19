import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/storage/local_preferences.dart';
import '../domain/vendor_profile.dart';

const vendorShopNameStorageKey = 'vendor_shop_name';
const vendorProfileStorageKey = 'vendor_profile_json';

class VendorProfileLocalStore {
  VendorProfileLocalStore(this._prefs);

  final SharedPreferences _prefs;

  String? loadShopName() {
    final name = _prefs.getString(vendorShopNameStorageKey);
    if (name == null || name.trim().isEmpty) return null;
    return name.trim();
  }

  Future<void> saveShopName(String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      return _prefs.remove(vendorShopNameStorageKey);
    }
    return _prefs.setString(vendorShopNameStorageKey, trimmed);
  }

  VendorProfile? loadProfile() {
    final raw = _prefs.getString(vendorProfileStorageKey);
    if (raw == null || raw.isEmpty) return null;
    try {
      final json = jsonDecode(raw) as Map<String, dynamic>;
      final profile = VendorProfile.fromJson(json);
      if (profile.id.isEmpty || profile.name.trim().isEmpty) return null;
      return profile;
    } on FormatException {
      return null;
    }
  }

  Future<void> saveProfile(VendorProfile profile) async {
    await saveShopName(profile.name);
    await _prefs.setString(
      vendorProfileStorageKey,
      jsonEncode(_profileToJson(profile)),
    );
  }

  Future<void> saveProfileFromApi(Map<String, dynamic> json) async {
    final profile = VendorProfile.fromJson(json);
    if (profile.id.isEmpty) return;
    await saveProfile(profile);
  }

  Future<void> clear() async {
    await _prefs.remove(vendorShopNameStorageKey);
    await _prefs.remove(vendorProfileStorageKey);
  }

  Map<String, dynamic> _profileToJson(VendorProfile profile) {
    return {
      'id': profile.id,
      'name': profile.name,
      'nazdikwalaId': profile.nazdikwalaId,
      'category': profile.category,
      'description': profile.description,
      'address': profile.address,
      'locality': profile.locality,
      'phone': profile.phone,
      'coverImageUrl': profile.coverImageUrl,
      'imageUrl': profile.imageUrl,
      'isVerified': profile.isVerified,
      'verificationStatus': profile.verificationStatus,
      'operationalStatus': profile.operationalStatus,
      'isOpen': profile.isOpen,
      'isLateNight': profile.isLateNight,
      'supportsDelivery': profile.supportsDelivery,
      'supportsBooking': profile.supportsBooking,
      'deliveryFeeMinor': profile.deliveryFeeMinor,
      'operatingHours': profile.operatingHours.map((e) => e.toJson()).toList(),
      if (profile.paymentProfile != null)
        'paymentProfile': {
          'paymentFlow': profile.paymentProfile!.paymentFlow,
          'upiId': profile.paymentProfile!.upiId,
          'upiQrUrl': profile.paymentProfile!.upiQrUrl,
        },
    };
  }
}

final vendorProfileLocalStoreProvider = Provider<VendorProfileLocalStore>((ref) {
  return VendorProfileLocalStore(ref.watch(sharedPreferencesProvider));
});
