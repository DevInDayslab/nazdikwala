import 'package:customer_app/features/home/presentation/widgets/home_category_row.dart';
import 'package:customer_app/features/home/presentation/widgets/home_folder_tabs.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<void> pump(WidgetTester tester, Widget child) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: child)));
  }

  Widget panel(int selected) => HomeFolderTabsPanel(
    tabs: [
      for (final label in ['One', 'Two', 'Three', 'Four', 'Five'])
        HomeFolderTab(label: label, icon: Icons.star),
    ],
    selectedIndex: selected,
    child: const SizedBox(height: 40),
  );

  double position(WidgetTester tester) => tester
      .widgetList<CustomPaint>(find.byType(CustomPaint))
      .map((paint) => paint.painter)
      .whereType<FolderTabsPainter>()
      .single
      .position
      .value;

  testWidgets('selection glides to the new tab and scrolls it into view', (
    tester,
  ) async {
    await pump(tester, panel(0));
    expect(position(tester), 0);

    await pump(tester, panel(3));
    await tester.pump(const Duration(milliseconds: 100));
    expect(position(tester), greaterThan(0));
    expect(position(tester), lessThan(3));

    await tester.pumpAndSettle();
    expect(position(tester), 3);
    final box = tester.getRect(find.byKey(const Key('folder-tab-3')));
    expect(box.left, greaterThanOrEqualTo(0));
    expect(box.right, lessThanOrEqualTo(390));
  });

  testWidgets('hero tabs show three and a half, picture above name', (
    tester,
  ) async {
    await pump(
      tester,
      HomeFolderTabsPanel(
        onHero: true,
        tabs: [
          for (final label in ['One', 'Two', 'Three', 'Four', 'Five'])
            HomeFolderTab(label: label, icon: Icons.star),
        ],
        selectedIndex: 0,
        child: const SizedBox(height: 40),
      ),
    );
    final tab = tester.getRect(find.byKey(const Key('folder-tab-0')));
    expect(tab.left, 0);
    expect(tab.width, closeTo(390 / 3.5, 0.1));
    expect(
      tester.getCenter(find.byIcon(Icons.star).first).dy,
      lessThan(tester.getCenter(find.text('One')).dy),
    );
  });

  testWidgets('a short category row fills the width', (tester) async {
    await pump(
      tester,
      HomeCategoryRow(
        items: [
          for (final label in ['A', 'B', 'C', 'D'])
            HomeCategoryItem(
              icon: Icons.star,
              label: label,
              iconColor: Colors.black,
              iconBgColor: Colors.white,
            ),
        ],
      ),
    );
    final last = tester.getRect(find.byKey(const Key('category-item-3')));
    expect(last.right, closeTo(378, 1));
  });
}
