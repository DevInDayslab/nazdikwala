import 'package:customer_app/core/theme/app_colors.dart';
import 'package:customer_app/core/theme/app_text.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('type scale uses Figtree with the specified sizes and weights', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    late BuildContext c;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) {
            c = context;
            return const SizedBox();
          },
        ),
      ),
    );

    final styles = {
      AppText.display(c): (24.0, FontWeight.w800, AppColors.navy),
      AppText.headline(c): (18.0, FontWeight.w700, AppColors.navy),
      AppText.title(c): (15.0, FontWeight.w600, AppColors.navy),
      AppText.body(c): (14.0, FontWeight.w400, AppColors.textPrimary),
      AppText.label(c): (13.0, FontWeight.w600, AppColors.textPrimary),
      AppText.caption(c): (12.0, FontWeight.w500, AppColors.textSecondary),
      AppText.price(c): (16.0, FontWeight.w700, AppColors.navy),
    };
    styles.forEach((style, expected) {
      expect(style.fontSize, expected.$1);
      expect(style.fontWeight, expected.$2);
      expect(style.color, expected.$3);
      expect(style.fontFamily, contains('Figtree'));
    });
    expect(AppText.caption(c, color: Colors.red).color, Colors.red);
  });
}
