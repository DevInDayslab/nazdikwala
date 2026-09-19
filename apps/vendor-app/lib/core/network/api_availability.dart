import 'package:flutter/foundation.dart';

const apiUnreachableMessage =
    "Can't reach Nazdikwala. Check your internet connection.";

const apiConnectTimeout = Duration(seconds: 8);

bool isUnreachableHttpStatus(int? statusCode) {
  return statusCode == 502 || statusCode == 503 || statusCode == 504;
}

class ApiAvailability extends ChangeNotifier {
  var _unreachable = false;

  bool get isUnreachable => _unreachable;

  void markUnreachable() {
    if (_unreachable) return;
    _unreachable = true;
    notifyListeners();
  }

  void markReachable() {
    if (!_unreachable) return;
    _unreachable = false;
    notifyListeners();
  }
}
