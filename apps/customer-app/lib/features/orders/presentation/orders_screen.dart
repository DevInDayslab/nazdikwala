import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/widgets/tab_page_scaffold.dart';

class OrdersScreen extends StatelessWidget {
  const OrdersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const TabPageScaffold(
      title: 'Orders',
      icon: LucideIcons.clipboardList,
      subtitle: 'Your orders will appear here once you place one.',
    );
  }
}
