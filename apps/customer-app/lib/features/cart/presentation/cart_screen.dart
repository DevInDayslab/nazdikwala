import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/widgets/tab_page_scaffold.dart';

class CartScreen extends StatelessWidget {
  const CartScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const TabPageScaffold(
      title: 'Cart',
      icon: LucideIcons.shoppingCart,
      subtitle: 'Items you add will show up here before checkout.',
    );
  }
}
