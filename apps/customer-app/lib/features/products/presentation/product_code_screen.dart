import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import 'product_detail_screen.dart';

final _productIdByCodeProvider = FutureProvider.autoDispose
    .family<String, String>((ref, code) async {
      final body = await ref
          .watch(apiClientProvider)
          .getJson('/v1/products/by-code/${Uri.encodeComponent(code)}');
      return body['id'] as String;
    });

/// Opens a shared `gloxal.com/p/<code>` link on that product's page.
class ProductCodeScreen extends ConsumerWidget {
  const ProductCodeScreen({required this.code, super.key});

  final String code;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ref
        .watch(_productIdByCodeProvider(code))
        .when(
          data: (id) => ProductDetailScreen(productId: id),
          loading: () => _message(const CircularProgressIndicator()),
          error: (_, _) => _message(
            TextButton(
              onPressed: () => ref.invalidate(_productIdByCodeProvider(code)),
              child: const Text('Could not open this product. Try again'),
            ),
          ),
        );
  }

  Widget _message(Widget child) => Scaffold(
    appBar: AppBar(),
    body: Center(child: child),
  );
}
