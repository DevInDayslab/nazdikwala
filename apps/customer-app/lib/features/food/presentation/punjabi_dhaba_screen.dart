import 'package:flutter/material.dart';

import '../../shops/presentation/shop_detail_screen.dart';

class PunjabiDhabaScreen extends StatelessWidget {
  const PunjabiDhabaScreen({
    super.key,
    this.restaurantId = 'punjabi-dhaba',
  });

  final String restaurantId;

  @override
  Widget build(BuildContext context) {
    return ShopDetailScreen(shopId: restaurantId);
  }
}
