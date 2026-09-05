import '../../profile/data/profile_models.dart';

class CustomerWallet {
  const CustomerWallet({
    required this.balanceRupees,
    this.transactions = const [],
  });

  factory CustomerWallet.fromJson(Map<String, dynamic> json) {
    final balanceMinor = json['balanceMinor'] as int? ?? 0;
    final rows = json['transactions'] as List<dynamic>? ?? [];
    return CustomerWallet(
      balanceRupees: (balanceMinor / 100).round(),
      transactions: rows
          .map((item) => WalletTransaction.fromApi(item as Map<String, dynamic>))
          .toList(),
    );
  }

  final int balanceRupees;
  final List<WalletTransaction> transactions;
}

class WalletTopUpSession {
  const WalletTopUpSession({
    required this.razorpayOrderId,
    required this.amountMinor,
    required this.keyId,
    this.captured = false,
  });

  factory WalletTopUpSession.fromJson(Map<String, dynamic> json) {
    return WalletTopUpSession(
      razorpayOrderId: json['razorpayOrderId'] as String? ?? '',
      amountMinor: json['amountMinor'] as int? ?? 0,
      keyId: json['keyId'] as String? ?? '',
      captured: json['captured'] as bool? ?? false,
    );
  }

  final String razorpayOrderId;
  final int amountMinor;
  final String keyId;
  final bool captured;
}

class PremiumCheckoutSession {
  const PremiumCheckoutSession({
    required this.subscriptionId,
    required this.razorpaySubscriptionId,
    required this.keyId,
    required this.amountMinor,
    this.alreadyActive = false,
  });

  factory PremiumCheckoutSession.fromJson(Map<String, dynamic> json) {
    return PremiumCheckoutSession(
      subscriptionId: json['subscriptionId'] as String? ?? '',
      razorpaySubscriptionId: json['razorpaySubscriptionId'] as String? ?? '',
      keyId: json['keyId'] as String? ?? '',
      amountMinor: json['amountMinor'] as int? ?? 0,
      alreadyActive: json['alreadyActive'] as bool? ?? false,
    );
  }

  final String subscriptionId;
  final String razorpaySubscriptionId;
  final String keyId;
  final int amountMinor;
  final bool alreadyActive;
}

class PremiumSubscriptionStatus {
  const PremiumSubscriptionStatus({
    required this.isPremium,
    this.planName,
    this.status,
    this.expiresAt,
  });

  factory PremiumSubscriptionStatus.fromJson(Map<String, dynamic> json) {
    final subscription = json['subscription'] as Map<String, dynamic>?;
    final plan = subscription?['plan'] as Map<String, dynamic>?;
    return PremiumSubscriptionStatus(
      isPremium: json['isPremium'] as bool? ?? false,
      planName: plan?['name'] as String?,
      status: subscription?['status'] as String?,
      expiresAt: DateTime.tryParse(subscription?['expiresAt'] as String? ?? ''),
    );
  }

  final bool isPremium;
  final String? planName;
  final String? status;
  final DateTime? expiresAt;
}
