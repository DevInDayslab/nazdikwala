import 'package:customer_app/core/theme/app_colors.dart';
import 'package:customer_app/features/home/presentation/widgets/home_card_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

void main() {
  testWidgets('missing image shows a neutral tile, not the item colour', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Center(
          child: HomeCardImage(
            width: 100,
            height: 100,
            imageColor: Colors.brown,
            placeholderIcon: LucideIcons.package,
          ),
        ),
      ),
    );

    final box = tester.widget<Container>(
      find.descendant(
        of: find.byType(HomeCardImage),
        matching: find.byType(Container),
      ),
    );
    expect(box.color, AppColors.tile);
    final icon = tester.widget<Icon>(find.byIcon(LucideIcons.package));
    expect(icon.color, AppColors.textMuted);
  });
}
