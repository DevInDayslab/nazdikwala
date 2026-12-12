import 'package:customer_app/features/home/data/home_mock_data.dart';
import 'package:customer_app/features/home/presentation/widgets/home_brands_section.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('brands sit four across with no sideways scrolling', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    String? tapped;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: HomeBrandsSection(
            brands: HomeMockData.sampleBrands,
            onBrandTap: (name) => tapped = name,
          ),
        ),
      ),
    );

    final tiles = [
      for (final brand in HomeMockData.sampleBrands.take(5))
        tester.getRect(find.byKey(ValueKey('home-brand-${brand.name}'))),
    ];
    expect(tiles[3].top, tiles[0].top);
    expect(tiles[3].right, lessThanOrEqualTo(360));
    expect(tiles[4].top, greaterThan(tiles[0].bottom));
    expect(tiles[4].left, tiles[0].left);
    await tester.tap(
      find.byKey(
        ValueKey('home-brand-${HomeMockData.sampleBrands.first.name}'),
      ),
    );
    expect(tapped, HomeMockData.sampleBrands.first.name);
  });
}
