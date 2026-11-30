import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/gen/app_localizations.dart';
import '../session/session_controller.dart';
import '../widgets/dialogs.dart';
import 'redirect.dart';
import 'routes.dart';

/// Ilova ichidagi havolani to'g'ri usulda ochadi (navigatsiya tekshiruvi,
/// 2026-11-18):
///
/// - Hisob ocha olmaydigan sahifa ([appRedirect] uni boshqa joyga
///   yo'naltiradi — masalan, `secure_chat` yopiq advokatning chati) ochilmaydi,
///   "Bu bo'lim hisobingiz uchun yopilgan" deyiladi. Sababi: `push` qilingan
///   yo'l pastki menyu ildiziga (kabinet) yo'naltirilsa, go_router qobiq
///   sahifasini ikkinchi marta qo'yadi va navigator buziladi (takroriy kalit).
/// - Pastki menyu bo'limining ildizi ([Routes.isTabRoot]) — `go`.
/// - Shu sahifa joriy sahifaning aynan ostida turgan bo'lsa — unga qaytadi
///   (`pop`): bir-birini ochadigan ikki sahifa (hujjatlar katalogi ↔
///   "Yuridik hujjatlarim", Tezkor ↔ "Mening so'rovlarim", so'rov ↔ chat)
///   stekni cheksiz o'stirmasin.
/// - Qolgani — ustiga (`push`, orqaga yo'l bilan).
void openRoute(BuildContext context, String location) {
  final session = ProviderScope.containerOf(context, listen: false).read(sessionProvider);
  final target = Uri.parse(location);
  if (appRedirect(session: session, consentRequired: false, path: target.path) != null) {
    showSnack(context, AppLocalizations.of(context).commonPageClosed);
    return;
  }
  final router = GoRouter.of(context);
  if (Routes.isTabRoot(location)) {
    router.go(location);
    return;
  }
  final below = routeBelowTop(router.routerDelegate.currentConfiguration);
  if (below != null && Uri.parse(below) == target) {
    router.pop();
  } else {
    unawaited(router.push(location));
  }
}

/// Eng ustki sahifaning ostidagi sahifa manzili (ildiz navigatorida); u
/// pastki menyu (qobiq) yoki stekda bitta sahifa bo'lsa — null.
@visibleForTesting
String? routeBelowTop(RouteMatchList config) {
  final matches = config.matches;
  if (matches.length < 2) return null;
  final below = matches[matches.length - 2];
  if (below is ImperativeRouteMatch) return below.matches.uri.toString();
  if (below is RouteMatch) return below.matchedLocation;
  return null;
}
