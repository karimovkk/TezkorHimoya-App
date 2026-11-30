import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart' show BuildContext;

/// "Mijozdan hujjat so'rash" sahifalari yo'llari router'da bormi (2026-11-21).
///
/// Yo'llarning o'zi — `Routes.requestedDocs` / `Routes.requestedDoc`
/// (mijoz) va `Routes.sellerDocRequests` / `Routes.sellerDocRequestsFor`
/// (advokat/yurist); ular `app_router.dart` da ildiz navigatorida ro'yxatdan
/// o'tgan. Bu tekshiruv kirish nuqtalari uchun himoya bo'lib qoladi: yo'l
/// router'da bo'lmasa (masalan, faqat bir nechta yo'lli test routeri) profil
/// qatori, "Barchasi" va "Hammasini ko'rish" chizilmaydi — bosilganda
/// "sahifa topilmadi" chiqmasin.
abstract final class DocRequestRoutes {
  /// [location] router'da bormi. Router yo'q (sahifa to'g'ridan-to'g'ri,
  /// testlar) — bor deb hisoblanadi.
  static bool registered(BuildContext context, String location) {
    final router = GoRouter.maybeOf(context);
    if (router == null) return true;
    try {
      return !router.configuration.findMatch(Uri.parse(location)).isError;
    } catch (_) {
      return false;
    }
  }
}
