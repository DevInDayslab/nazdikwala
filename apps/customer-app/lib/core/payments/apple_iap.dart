import 'dart:async';

import 'package:in_app_purchase/in_app_purchase.dart';

/// Product id of the auto-renewing monthly Premium subscription. Must match the
/// product created in App Store Connect and the backend `APPLE_IAP_PRODUCT_ID`.
const applePremiumProductId = 'com.gloxal.customer.premium.monthly';

class AppleIapException implements Exception {
  const AppleIapException(this.message);
  final String message;
  @override
  String toString() => message;
}

/// The user closed the Apple payment sheet.
class AppleIapCancelled implements Exception {
  const AppleIapCancelled();
}

/// A finished Apple purchase that the server must verify before it is closed.
class AppleIapReceipt {
  AppleIapReceipt._(this.transactionId, this._details);

  /// Sent to the backend, which asks Apple whether it is genuine.
  final String transactionId;
  final PurchaseDetails _details;

  /// Tells Apple the purchase was delivered. Call only after the server says
  /// Premium is active; otherwise Apple re-delivers it on the next launch.
  Future<void> finish() async {
    if (_details.pendingCompletePurchase) {
      await InAppPurchase.instance.completePurchase(_details);
    }
  }
}

/// Thin wrapper over StoreKit for the Premium subscription.
class AppleIap {
  AppleIap({InAppPurchase? store}) : _store = store ?? InAppPurchase.instance;

  final InAppPurchase _store;

  Future<ProductDetails?> loadProduct() async {
    if (!await _store.isAvailable()) return null;
    final response = await _store.queryProductDetails({applePremiumProductId});
    return response.productDetails.isEmpty
        ? null
        : response.productDetails.first;
  }

  /// Opens Apple's payment sheet and resolves with the purchase.
  Future<AppleIapReceipt> buy(ProductDetails product) {
    return _await(
      () => _store.buyNonConsumable(
        purchaseParam: PurchaseParam(productDetails: product),
      ),
    );
  }

  /// Re-delivers purchases made earlier with this Apple ID. Resolves with the
  /// newest one, or null when there is nothing to restore.
  Future<AppleIapReceipt?> restore() async {
    try {
      return await _await(
        _store.restorePurchases,
        timeout: const Duration(seconds: 12),
      );
    } on TimeoutException {
      return null;
    }
  }

  Future<AppleIapReceipt> _await(
    Future<void> Function() start, {
    Duration? timeout,
  }) async {
    final done = Completer<AppleIapReceipt>();
    late final StreamSubscription<List<PurchaseDetails>> sub;
    sub = _store.purchaseStream.listen((purchases) {
      for (final purchase in purchases) {
        if (purchase.productID != applePremiumProductId || done.isCompleted) {
          continue;
        }
        switch (purchase.status) {
          case PurchaseStatus.purchased:
          case PurchaseStatus.restored:
            final id = purchase.purchaseID;
            if (id == null || id.isEmpty) {
              done.completeError(
                const AppleIapException('Apple did not return a purchase id.'),
              );
            } else {
              done.complete(AppleIapReceipt._(id, purchase));
            }
          case PurchaseStatus.canceled:
            done.completeError(const AppleIapCancelled());
            if (purchase.pendingCompletePurchase) {
              _store.completePurchase(purchase);
            }
          case PurchaseStatus.error:
            done.completeError(
              AppleIapException(
                purchase.error?.message ?? 'The App Store purchase failed.',
              ),
            );
            if (purchase.pendingCompletePurchase) {
              _store.completePurchase(purchase);
            }
          case PurchaseStatus.pending:
            break;
        }
      }
    });
    try {
      await start();
      final future = timeout == null
          ? done.future
          : done.future.timeout(timeout);
      return await future;
    } finally {
      await sub.cancel();
    }
  }
}
