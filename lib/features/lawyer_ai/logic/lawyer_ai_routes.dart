import 'package:tezkor_himoya_app/core/router/redirect.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';

/// TH AI javobidagi havola (web yo'li va/yoki `page_id`) → ilova yo'li.
/// Faqat ruxsat ro'yxatidagi sahifalar; qolgani — '' (havola oddiy matn bo'lib
/// qoladi, hech qachon xato sahifa ochilmaydi).
///
/// Web manbasi: `law/lib/services/copilotPanel.ts` (`copilotRoute`),
/// `law/lib/aiPages.ts` (`aiSafePath`, `aiRouteFor`).
///
/// 1. Yo'l `/` bilan boshlanadi, `//`, bo'sh joy va `\` yo'q, `.`/`..` bo'lak yo'q.
/// 2. `{x}`, `[x]`, `:x` — [params] dan (bo'lmasa — yo'l tashlanadi).
/// 3. `?…` va `#…` kesiladi, til prefiksi (`/uz`, `/ru`, `/en`) olib tashlanadi.
/// 4. `/portal/(advocate|lawyer|advokat|yurist)/…` — advokat kabineti sahifalari.
/// 5. Yo'l topilmasa — `page_id` bo'yicha.
String lawyerAiRoute({String route = '', String pageId = '', Map<String, String> params = const {}}) {
  final direct = _fromRoute(route, params);
  if (direct.isNotEmpty) return direct;
  return _byPage[pageId.trim()] ?? '';
}

/// Bu yo'lni hisob ochishi mumkinmi (rol siyosati, tasdiq, maxfiy chat —
/// [appRedirect]). Mumkin bo'lmasa "Ochish" ko'rsatilmaydi.
bool lawyerAiCanOpen(SessionState session, String route) {
  if (route.isEmpty) return false;
  final path = Uri.tryParse(route)?.path ?? '';
  if (path.isEmpty) return false;
  return appRedirect(session: session, consentRequired: false, path: path) == null;
}

final _placeholder = RegExp(r'\{([A-Za-z0-9_]+)\}|\[([A-Za-z0-9_]+)\]|(?<=/):([A-Za-z_][A-Za-z0-9_]*)');
final _unsafeChars = RegExp(r'[\s\\]');
final _dotSegment = RegExp(r'(^|/|%2f|%5c)(\.|%2e){1,2}(/|%2f|%5c|$)', caseSensitive: false);
final _encodedSlash = RegExp('%2f|%5c', caseSensitive: false);
final _locale = RegExp(r'^/(uz|ru|en)(?=/|$)');
final _seller = RegExp(r'^/portal/(advocate|lawyer|advokat|yurist)(/.*)?$');
final _id = RegExp(r'^[A-Za-z0-9_-]{1,128}$');

/// Sahifa `page_id` si → ilova yo'li (web `aiPages.ts` `PAGE_ROUTE` dan advokatga tegishlilari).
const _byPage = {
  'lawyer_dashboard': Routes.cabinet,
  'lawyer_document_requests': Routes.sellerDocumentsList,
  'lawyer_clients': Routes.sellerClients,
  'notifications': Routes.notifications,
};

/// Kabinetdan tashqaridagi eski web yo'llari (`LEGACY_ROUTE`, `ROUTE_ALLOW`).
const _legacy = {'/notifications': Routes.notifications};

String _fromRoute(String route, Map<String, String> params) {
  var raw = route.trim();
  if (raw.isEmpty || !raw.startsWith('/') || raw.startsWith('//') || _unsafeChars.hasMatch(raw)) return '';
  var missing = false;
  raw = raw.replaceAllMapped(_placeholder, (m) {
    final value = (params[m[1] ?? m[2] ?? m[3] ?? ''] ?? '').trim();
    if (value.isEmpty) {
      missing = true;
      return '';
    }
    return Uri.encodeComponent(value);
  });
  if (missing) return '';
  final cut = raw.indexOf(RegExp('[?#]'));
  var path = cut < 0 ? raw : raw.substring(0, cut);
  if (_dotSegment.hasMatch(path) || _encodedSlash.hasMatch(path)) return '';
  if (Uri.tryParse(path) == null) return '';
  path = path.replaceFirst(_locale, '');
  if (path.length > 1) path = path.replaceFirst(RegExp(r'/+$'), '');
  if (path.isEmpty) path = '/';
  final legacy = _legacy[path];
  if (legacy != null) return legacy;
  final m = _seller.firstMatch(path);
  if (m == null) return '';
  final segments = (m[2] ?? '').split('/').where((s) => s.isNotEmpty).map(_decode).toList();
  if (segments.contains(null)) return '';
  return _tail(segments.cast<String>());
}

String? _decode(String s) {
  try {
    return Uri.decodeComponent(s);
  } on ArgumentError {
    return null;
  } on FormatException {
    return null;
  }
}

/// Kabinet ichidagi yo'l (`/portal/advocate` dan keyingi bo'laklar) → ilova yo'li.
String _tail(List<String> s) => switch (s) {
  [] => Routes.cabinet,
  ['marketplace-orders'] => Routes.sellerRequestsAt(Routes.sectionActive),
  ['marketplace-orders', final id] when _id.hasMatch(id) => Routes.sellerOrder(id),
  ['opportunities'] || ['marketplace'] => Routes.sellerRequestsAt(Routes.sectionNew),
  ['urgent'] => Routes.sellerUrgentList,
  ['document-requests'] => Routes.sellerDocumentsList,
  ['document-requests', final id] when _id.hasMatch(id) => Routes.sellerDocument(id),
  ['cases'] => Routes.cases,
  ['services'] => Routes.services,
  ['profile'] => Routes.sellerProfile,
  ['support'] => Routes.support,
  ['notifications'] => Routes.notifications,
  ['messages'] || ['chat'] => Routes.sellerChats,
  // Ish joyi sahifalari (2026-11-23; web portal papkalari bilan bir xil nom).
  // Hisob ocha olmaydigani (yuristga Tashkilot, advokatga Shablonlar, rol
  // siyosati) — "Ochish" yo'q ([lawyerAiCanOpen] → [appRedirect]).
  ['clients'] => Routes.sellerClients,
  ['calendar'] => Routes.sellerCalendar,
  ['tasks'] => Routes.sellerTasks,
  ['files'] => Routes.sellerFiles,
  ['meetings'] => Routes.meetings,
  ['organization'] => Routes.organizations,
  ['organization', final id] when _id.hasMatch(id) => Routes.organization(id),
  ['feedback'] => Routes.supportFeedback,
  ['documents'] => Routes.sellerTemplates,
  _ => '',
};
