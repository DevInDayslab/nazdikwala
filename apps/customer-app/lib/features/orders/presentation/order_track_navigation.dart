import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/routing/routes.dart';

void openOrderTrack(BuildContext context, String orderId) {
  context.push(AppRoutes.trackOrderPath(orderId));
}
