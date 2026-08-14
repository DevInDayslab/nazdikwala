import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../home/presentation/widgets/home_bottom_nav.dart';

class CustomerShell extends StatelessWidget {
  const CustomerShell({
    super.key,
    required this.navigationShell,
  });

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context) {
    final selected = HomeNavItem.values[navigationShell.currentIndex];

    return Scaffold(
      backgroundColor: AppColors.homeBg,
      body: navigationShell,
      bottomNavigationBar: HomeBottomNav(
        selected: selected,
        onItemSelected: (item) {
          navigationShell.goBranch(
            item.index,
            initialLocation: item.index == navigationShell.currentIndex,
          );
        },
      ),
    );
  }
}
