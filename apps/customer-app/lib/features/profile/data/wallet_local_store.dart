import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/storage/local_preferences.dart';
import 'profile_models.dart';
import 'wallet_models.dart';

const customerWalletCacheKey = 'customer_wallet_cache_v1';
const customerSessionUserIdKey = 'customer_session_user_id';

/// ponytail: caches at most 40 ledger rows for offline display; server remains authoritative.
const _maxCachedTransactions = 40;

class CachedCustomerWallet {
  const CachedCustomerWallet({
    required this.userId,
    required this.balanceMinor,
    this.transactions = const [],
    this.syncedAt,
  });

  final String userId;
  final int balanceMinor;
  final List<WalletTransaction> transactions;
  final DateTime? syncedAt;

  int get balanceRupees => (balanceMinor / 100).round();
}

class WalletLocalStore {
  WalletLocalStore(this._prefs);

  final SharedPreferences _prefs;

  String? get sessionUserId => _prefs.getString(customerSessionUserIdKey);

  CachedCustomerWallet? loadForActiveSession() {
    final userId = sessionUserId;
    if (userId == null || userId.isEmpty) {
      return null;
    }
    return _loadIfMatchesUser(userId);
  }

  CachedCustomerWallet? _loadIfMatchesUser(String userId) {
    if (!_prefs.containsKey(customerWalletCacheKey)) {
      return null;
    }
    final raw = _prefs.getString(customerWalletCacheKey);
    if (raw == null || raw.isEmpty) {
      return null;
    }
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      final cachedUserId = decoded['userId'] as String? ?? '';
      if (cachedUserId != userId) {
        return null;
      }
      final balanceMinor = decoded['balanceMinor'] as int? ?? 0;
      final rows = decoded['transactions'] as List<dynamic>? ?? [];
      final syncedAt = DateTime.tryParse(decoded['syncedAt'] as String? ?? '');
      return CachedCustomerWallet(
        userId: cachedUserId,
        balanceMinor: balanceMinor,
        transactions: rows
            .map((row) => _transactionFromJson(row as Map<String, dynamic>))
            .toList(),
        syncedAt: syncedAt,
      );
    } catch (_) {
      return null;
    }
  }

  Future<void> save(String userId, CustomerWallet wallet) async {
    if (userId.isEmpty) return;
    final trimmed = wallet.transactions.take(_maxCachedTransactions).toList();
    final payload = <String, dynamic>{
      'userId': userId,
      'balanceMinor': wallet.balanceMinor,
      'syncedAt': DateTime.now().toUtc().toIso8601String(),
      'transactions': trimmed.map(_transactionToJson).toList(),
    };
    await _prefs.setString(customerWalletCacheKey, jsonEncode(payload));
    await _prefs.setString(customerSessionUserIdKey, userId);
  }

  /// Clears wallet cache when a different user signs in; records the new session user.
  Future<void> prepareSessionUser(String userId) async {
    if (userId.isEmpty) return;
    final current = sessionUserId;
    if (current != null && current.isNotEmpty && current != userId) {
      await clear();
    }
    await _prefs.setString(customerSessionUserIdKey, userId);
  }

  Future<void> clear() async {
    await _prefs.remove(customerWalletCacheKey);
    await _prefs.remove(customerSessionUserIdKey);
  }

  static Map<String, dynamic> _transactionToJson(WalletTransaction item) {
    return {
      'id': item.id,
      'title': item.title,
      'date': item.date.toUtc().toIso8601String(),
      'amount': item.amount,
    };
  }

  static WalletTransaction _transactionFromJson(Map<String, dynamic> json) {
    return WalletTransaction(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? 'Wallet',
      date:
          DateTime.tryParse(json['date'] as String? ?? '')?.toLocal() ??
          DateTime.now(),
      amount: json['amount'] as int? ?? 0,
    );
  }
}

final walletLocalStoreProvider = Provider<WalletLocalStore>((ref) {
  return WalletLocalStore(ref.watch(sharedPreferencesProvider));
});
