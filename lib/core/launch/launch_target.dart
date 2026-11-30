import 'package:flutter/foundation.dart';

import 'package:tezkor_himoya_app/core/launch/launch_key.dart';
import 'package:tezkor_himoya_app/core/launch/launch_request.dart';
import 'package:tezkor_himoya_app/core/live_activity/live_route.dart';
import 'package:tezkor_himoya_app/core/router/redirect.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/session/app_user.dart';
import 'package:tezkor_himoya_app/core/session/role_policy.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';

/// Ochish so'rovi bo'yicha qaror ([resolveLaunch]).
@immutable
sealed class LaunchDecision {
  const LaunchDecision();
}

/// [location] ochiladi: [push] — joriy sahifa ustiga (orqaga yo'l saqlanadi),
/// aks holda `go` (pastki menyu bo'limi — [Routes.isTabRoot]). [notice] —
/// so'ralgan bo'lim bu hisob uchun yo'q yoki yopiq edi, o'rniga bosh sahifa
/// ochildi ("Bu bo'lim hisobingiz uchun yopilgan").
final class LaunchOpen extends LaunchDecision {
  const LaunchOpen(this.location, {required this.push, this.notice = false});

  final String location;
  final bool push;
  final bool notice;

  @override
  bool operator ==(Object other) =>
      other is LaunchOpen && other.location == location && other.push == push && other.notice == notice;

  @override
  int get hashCode => Object.hash(location, push, notice);

  @override
  String toString() => 'LaunchOpen($location, push: $push, notice: $notice)';
}

/// Hozircha ochilmaydi (kirilmagan, majburiy roziliklar yoki rol siyosati
/// kutilmoqda) — so'rov navbatda qoladi.
final class LaunchWait extends LaunchDecision {
  const LaunchWait();

  @override
  String toString() => 'LaunchWait';
}

/// Hech narsa ochilmaydi — so'rov tashlanadi.
final class LaunchIgnore extends LaunchDecision {
  const LaunchIgnore();

  @override
  String toString() => 'LaunchIgnore';
}

/// Rolga qarab [key] qaysi sahifani ochadi; bu rolda bunday bo'lim yo'q
/// bo'lsa (masalan, advokatda SOS) — null. [question] — faqat AI uchun:
/// AI sahifasi uni yangi chatda o'zi yuboradi ([Routes.aiAsk]).
String? launchRouteFor(LaunchKey key, AppUser user, {String? question}) {
  if (user.isSeller) {
    return switch (key) {
      LaunchKey.home => Routes.cabinet,
      // 2026-11-21: "Buyurtmalar" — butun tab (filtrni tab o'zi tanlaydi), pastki
      // menyudagi bilan bir xil; eski `qa_requests` ham shu yerga.
      LaunchKey.orders || LaunchKey.requests => Routes.sellerRequests,
      LaunchKey.services => Routes.services,
      // Chatlar menyu ustida ochiladi (`push`) — mijozdagidek.
      LaunchKey.chats => Routes.sellerChats,
      LaunchKey.cases => Routes.cases,
      LaunchKey.profile => Routes.sellerProfile,
      LaunchKey.onboarding => Routes.onboarding,
      LaunchKey.ai || LaunchKey.sos || LaunchKey.urgent => null,
    };
  }
  if (user.isClient) {
    return switch (key) {
      LaunchKey.home => Routes.clientHome,
      LaunchKey.ai => question == null || question.isEmpty ? Routes.ai : Routes.aiAsk(question),
      LaunchKey.sos => Routes.sos,
      LaunchKey.urgent => Routes.urgent,
      LaunchKey.orders => Routes.orders,
      LaunchKey.chats => Routes.clientChats,
      LaunchKey.profile => Routes.clientProfile,
      LaunchKey.requests || LaunchKey.cases || LaunchKey.onboarding || LaunchKey.services => null,
    };
  }
  return null;
}

/// Hisobning bosh sahifasi (advokat — kabinet, mijoz — bosh sahifa).
String homeOf(SessionState s) => s.isSeller ? Routes.cabinet : Routes.clientHome;

/// Ochish so'rovi qayerga olib boradi (sof funksiya; navigatsiyani `app.dart`
/// qiladi):
///
/// - kirilmagan — kutadi (avval kirish; [LaunchWait]);
/// - xodim — hech narsa (ilova `/use-web` ni ko'rsatadi);
/// - Live Activity — avvalgi qoida ([liveRouteTarget]: ochib bo'lmasa — hech
///   narsa);
/// - bosh sahifa ([LaunchKey.home] — vidjet foniga bosish, noma'lum manzil) —
///   hech narsa: ilova o'zi ochiladi, ochiq sahifalar (yozilayotgan SOS, chat,
///   xarid formasi) yopilmaydi; sovuq ishga tushishda router baribir bosh
///   sahifada;
/// - manzil bu rolda yo'q yoki router uni boshqa joyga yo'naltiradi (rol
///   siyosati, tasdiqlanmagan advokat, yopiq chat) — bosh sahifa va xabar
///   ([LaunchOpen.notice]). `push` + tab ildiziga yo'naltirish go_router
///   navigatorini buzadi, shuning uchun yopiq sahifa umuman ochilmaydi;
/// - rol siyosati (`/me/navigation`) hali yuklanmoqda va sahifa faqat shu
///   sababli yopiq — kutadi (siyosat kelgach `app.dart` qayta urinadi;
///   "yopilgan" xabari noto'g'ri bo'lardi, so'rov esa yo'qolardi);
/// - majburiy roziliklar qabul qilinmagan ([consentRequired]) — rozilik
///   talab qilmaydigan sahifalar (SOS, Tezkor advokat, chatlar) darhol
///   ochiladi, qolgani roziliklardan keyin ([LaunchWait]);
LaunchDecision resolveLaunch(LaunchRequest r, SessionState s, {required bool consentRequired}) {
  final user = s.user;
  if (!s.isSignedIn || user == null) return const LaunchWait();
  if (user.appRole == AppRole.staff) return const LaunchIgnore();

  final route = r.route;
  if (route != null) {
    if (isLiveRoute(route) && _awaitsPolicy(s, route, consentRequired: consentRequired)) return const LaunchWait();
    final t = liveRouteTarget(route, s, consentRequired: consentRequired);
    return t == null ? const LaunchIgnore() : LaunchOpen(t.location, push: t.push);
  }

  final key = r.key ?? LaunchKey.home;
  if (key == LaunchKey.home) return const LaunchIgnore();
  final home = homeOf(s);
  final location = launchRouteFor(key, user, question: r.question);
  if (location == null) return LaunchOpen(home, push: false, notice: true);
  final path = Uri.parse(location).path;
  final redirect = appRedirect(session: s, consentRequired: consentRequired, path: path);
  if (redirect == null) return LaunchOpen(location, push: !Routes.isTabRoot(location));
  if (redirect == Routes.consents || _awaitsPolicy(s, path, consentRequired: consentRequired)) {
    return const LaunchWait();
  }
  return LaunchOpen(home, push: false, notice: true);
}

/// Rol siyosati hali yuklanmoqda va [path] faqat shu sababli yopiq: siyosatsiz
/// (hech narsa yashirilmagan) holda router uni ochardi. Boshqa sabab
/// (tasdiqlanmagan advokat, boshqa rol, yopiq chat, roziliklar) — false.
bool _awaitsPolicy(SessionState s, String path, {required bool consentRequired}) {
  if (s.policy.status != PolicyStatus.loading) return false;
  final redirect = appRedirect(session: s, consentRequired: consentRequired, path: path);
  if (redirect == null || redirect == Routes.consents) return false;
  final open = s.copyWith(policy: const RolePolicyState.off());
  return appRedirect(session: open, consentRequired: consentRequired, path: path) == null;
}
