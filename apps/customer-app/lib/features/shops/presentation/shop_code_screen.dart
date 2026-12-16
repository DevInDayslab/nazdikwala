import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../discovery/application/discovery_provider.dart';
import '../../search/data/shop_qr_lookup.dart';
import 'shop_detail_screen.dart';

final _shopByCodeProvider = FutureProvider.autoDispose.family((
  ref,
  String code,
) {
  return resolveShopFromQrId(
    shopId: code,
    repository: ref.watch(discoveryRepositoryProvider),
  );
});

/// Opens a shared `gloxal.com/<shop code>` link on that shop's page.
class ShopCodeScreen extends ConsumerWidget {
  const ShopCodeScreen({required this.code, super.key});

  final String code;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final shop = ref.watch(_shopByCodeProvider(code));
    return shop.when(
      data: (found) => found == null
          ? _message(const Text('This shop is not available'))
          : ShopDetailScreen(shopId: found.id),
      loading: () => _message(const CircularProgressIndicator()),
      error: (_, _) => _message(
        TextButton(
          onPressed: () => ref.invalidate(_shopByCodeProvider(code)),
          child: const Text('Could not load the shop. Try again'),
        ),
      ),
    );
  }

  Widget _message(Widget child) => Scaffold(
    appBar: AppBar(),
    body: Center(child: child),
  );
}
