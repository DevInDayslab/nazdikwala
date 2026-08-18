import 'package:flutter/material.dart';

final scaffoldMessengerKey = GlobalKey<ScaffoldMessengerState>();

void showAppSnackBar(SnackBar snackBar) {
  scaffoldMessengerKey.currentState?.showSnackBar(snackBar);
}
