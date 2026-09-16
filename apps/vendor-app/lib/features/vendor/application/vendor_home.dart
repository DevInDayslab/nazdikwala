import 'package:flutter/widgets.dart';

import '../../home/presentation/vendor_shell_screen.dart';
import '../../home/presentation/widgets/vendor_bottom_nav.dart';
import '../../onboarding/presentation/launch_confirmation_screen.dart';
import '../../onboarding/presentation/shop_setup_screen.dart';
import '../domain/vendor_profile.dart';

Widget vendorHomeFor(VendorProfile vendor) {
  if (vendor.isVerified) {
    return VendorShellScreen(
      shopName: vendor.name,
      initialTab: VendorNavItem.dashboard,
    );
  }
  return LaunchConfirmationScreen(
    shopName: vendor.name,
    verificationStatus: vendor.verificationStatus ?? 'PENDING',
  );
}

Widget vendorHomeOrSetup(VendorProfile? vendor) {
  if (vendor == null) return const ShopSetupScreen();
  return vendorHomeFor(vendor);
}
