import 'package:flutter/foundation.dart';

/// Premium is a digital feature, so iOS may only sell it through Apple's
/// in-app purchase (App Store 3.1.1). Until that exists, iOS offers no way to
/// buy it. Members who already have Premium keep it.
bool get canBuyPremium => defaultTargetPlatform != TargetPlatform.iOS;
