import '../../profile/data/profile_models.dart';

class CustomerWallet {
  const CustomerWallet({
    required this.balanceMinor,
    this.transactions = const [],
  });

  factory CustomerWallet.fromJson(Map<String, dynamic> json) {
    final balanceMinor = json['balanceMinor'] as int? ?? 0;
    final rows = json['transactions'] as List<dynamic>? ?? [];
    return CustomerWallet(
      balanceMinor: balanceMinor,
      transactions: rows
          .map(
            (item) => WalletTransaction.fromApi(item as Map<String, dynamic>),
          )
          .toList(),
    );
  }

  final int balanceMinor;
  final List<WalletTransaction> transactions;

  int get balanceRupees => (balanceMinor / 100).round();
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
    this.provider,
    this.startsAt,
    this.expiresAt,
    this.priceMinor = 9900,
  });

  factory PremiumSubscriptionStatus.fromJson(Map<String, dynamic> json) {
    final subscription = json['subscription'] as Map<String, dynamic>?;
    final plan = subscription?['plan'] as Map<String, dynamic>?;
    final plans = json['plans'] as List<dynamic>? ?? [];
    final listed = plans.isNotEmpty
        ? plans.first as Map<String, dynamic>
        : null;
    return PremiumSubscriptionStatus(
      isPremium: json['isPremium'] as bool? ?? false,
      planName: plan?['name'] as String? ?? listed?['name'] as String?,
      status: subscription?['status'] as String?,
      provider: subscription?['provider'] as String?,
      startsAt: DateTime.tryParse(subscription?['startsAt'] as String? ?? ''),
      expiresAt: DateTime.tryParse(subscription?['expiresAt'] as String? ?? ''),
      priceMinor:
          plan?['priceMinor'] as int? ?? listed?['priceMinor'] as int? ?? 9900,
    );
  }

  final bool isPremium;
  final String? planName;
  final String? status;
  final String? provider;
  final DateTime? startsAt;
  final DateTime? expiresAt;
  final int priceMinor;

  bool get isWallet => (provider ?? '').toUpperCase() == 'WALLET';
}
