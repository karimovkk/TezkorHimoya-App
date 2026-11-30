import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Joriy manzil (router bo'lmasa, masalan vidjet testida, null).
///
/// `GoRouterState` ga bog'lanadi: manzil o'zgarsa vidjet qayta quriladi.
Uri? routeUri(BuildContext context) =>
    GoRouter.maybeOf(context) == null ? null : GoRouterState.of(context).uri;

/// Joriy manzildagi so'rov parametri (`?q=...`), trim qilingan; yo'q bo'lsa ''.
String routeQuery(BuildContext context, String key) =>
    routeUri(context)?.queryParameters[key]?.trim() ?? '';
