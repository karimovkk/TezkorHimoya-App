import 'package:tezkor_himoya_app/core/router/redirect.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';

/// Live Activity (yoki undagi tugma) bosilganda (`tezkorhimoya://live?route=`)
/// ochilishi mumkin bo'lgan sahifalar: Tezkor advokat so'rovi, yordam
/// murojaati, advokatning javob muddati va topshirish muddati — marketplace
/// buyurtmasi yoki `GET /orders` taklifi (`DeadlineLive.route`; taklif
/// 2026-11-18 gacha ro'yxatda yo'q edi — bosish hech narsa ochmasdi), mijoz
/// buyurtmasi (`LiveKind.order`, 2026-11-21) va advokatga biriktirilgan
/// Tezkor so'rov (`LiveKind.duty`).
const liveRoutePrefixes = [
  '/c/urgent/requests/',
  '/support/',
  '/s/requests/orders/',
  '/s/requests/offers/',
  '/c/orders/',
  '/s/requests/urgent/',
];

/// Prefiks va bitta ID bo'lagi (`Routes.urgentRequest(id)` va h.k. —
/// `Uri.encodeComponent(id)`), boshqa hech narsa.
final _liveRoute = RegExp('^(?:${liveRoutePrefixes.map(RegExp.escape).join('|')})[^/?#]+\$');

/// [route] ilovaning o'z Live Activity sahifasimi (boshqa havola ochilmaydi).
///
/// Havolani (`tezkorhimoya://live?route=`) istalgan sayt yoki ilova ochishi
/// mumkin, shuning uchun tekshiruv qat'iy: faqat prefiks va bitta ID bo'lagi;
/// so'rov (`?`), fragment (`#`) va nuqtali bo'laklar (`..`, `%2E%2E`) yo'q.
/// `Uri.parse` (router ham) nuqtali bo'laklarni olib tashlaydi —
/// `/support/../c/ai?q=…` aslida AI sahifasi bo'lib, savolni o'zi yuborardi.
bool isLiveRoute(String route) {
  final u = Uri.tryParse(route);
  return u != null &&
      !u.hasScheme &&
      !u.hasAuthority &&
      !u.hasQuery &&
      !u.hasFragment &&
      u.path == route &&
      _liveRoute.hasMatch(route);
}

/// Bosilgan Live Activity qayerni ochadi:
///
/// - hisob ocha oladigan sahifa — o'zi (`push`: orqaga yo'l saqlanadi);
/// - router uni pastki menyu bo'limiga yo'naltiradigan bo'lsa (rol siyosati
///   yashirgan taklif, tasdiqlanmagan advokat, boshqa rolning eski Live
///   Activity'si) — o'sha bo'lim (`go`). `push` + tab ildiziga `redirect`
///   go_router'da qobiqni ikkinchi marta qo'yib, navigatorni buzadi;
/// - boshqa holatda (ilovaniki bo'lmagan havola, rozilik darvozasi) — null:
///   hech narsa ochilmaydi.
({String location, bool push})? liveRouteTarget(String route, SessionState session, {bool consentRequired = false}) {
  if (!isLiveRoute(route)) return null;
  final redirect = appRedirect(session: session, consentRequired: consentRequired, path: Uri.parse(route).path);
  // Pastki menyu ildizi hech qachon `push` qilinmaydi (bugun Live Activity
  // sahifalari ildiz emas — himoya kelajak uchun).
  if (redirect == null) return (location: route, push: !Routes.isTabRoot(route));
  return Routes.isTabRoot(redirect) ? (location: redirect, push: false) : null;
}
