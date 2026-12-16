import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/routing/routes.dart';
import '../../../core/theme/app_responsive.dart';
import '../../profile/presentation/widgets/profile_widgets.dart';
import '../data/home_mock_data.dart';
import 'widgets/home_brands_section.dart';

/// Every brand. Tapping one opens the normal search results for it.
class BrandsScreen extends StatelessWidget {
  const BrandsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    const brands = HomeMockData.sampleBrands;

    return ProfileSubScreenScaffold(
      title: 'Brands',
      child: LayoutBuilder(
        builder: (context, constraints) {
          final gap = r.rw(10);
          final padding = r.screenPadding.copyWith(
            top: r.rh(16),
            bottom: r.rh(24),
          );
          final tile =
              (constraints.maxWidth - padding.horizontal - gap * 3) / 4;
          return SingleChildScrollView(
            padding: padding,
            child: Wrap(
              spacing: gap,
              runSpacing: r.rw(16),
              children: [
                for (final brand in brands)
                  BrandChip(
                    brand: brand,
                    width: tile,
                    onTap: () =>
                        context.push(AppRoutes.searchResultsPath(brand.name)),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}
