import 'package:flutter/foundation.dart';

/// Premium is a digital feature. On iOS it is sold only through Apple's
/// in-app purchase (App Store 3.1.1); elsewhere through Razorpay or the wallet.
bool get isIosStore => defaultTargetPlatform == TargetPlatform.iOS;

/// Premium can be bought on every platform now.
bool get canBuyPremium => true;

/// Wallet top-ups fund digital goods (Premium, ads), so iOS hides the wallet.
bool get canUseWallet => !isIosStore;
