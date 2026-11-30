import '../session/app_user.dart';
import '../session/call_permissions.dart';
import '../session/role_policy.dart';
import '../session/session_controller.dart';
import 'routes.dart';

/// Kim qayerga yo'naltiriladi. go_router `redirect` ichida chaqiriladi.
///
/// Tartib:
/// 0. Kirish animatsiyasi tugamagan → `/splash` (ilova ochilganda bir marta).
/// 1. Sessiya noma'lum → `/splash`.
/// 2. Kirmagan → faqat `/auth` (xush kelibsiz) va `/auth/*`, `/legal/*`,
///    hujjat ko'ruvchisi (`/doc-view`), `/pending`, `/guest/*`; boshqasi —
///    xush kelibsiz sahifasi. Huquqiy hujjatlar va ko'ruvchi keyingi
///    qadamlarda ham (xodim, rozilik, tasdiqlanmagan advokat) ochiq.
/// 3. Xodim roli → `/use-web`.
/// 4. Majburiy roziliklar qabul qilinmagan → `/consents`.
/// 5. Advokat/yurist: mijoz yo'llari yopiq; cheklangan (tasdiqlanmagan)
///    rejimda faqat ruxsat etilgan sahifalar; rol siyosati yashirgan
///    sahifalar (`page_id` yoki `hidden_routes`) yopiq; "Hujjat shablonlari"
///    — faqat yurist, "Tashkilot" — faqat advokat, "Uchrashuvlar" —
///    `meetingsOpenFor` ochiq bo'lsa.
/// 6. Mijoz: advokat yo'llari yopiq.
///
/// Uchrashuvga taklif bo'yicha qo'shilish (`/calls/join`) — hamma kirgan
/// rolga ochiq, rozilik va tasdiqlanmagan hisob uni to'smaydi (qo'ng'iroq kabi).
String? appRedirect({
  required SessionState session,
  required bool consentRequired,
  required String path,
  bool introDone = true,
}) {
  bool under(String prefix) => path == prefix || path.startsWith('$prefix/');
  // Huquqiy hujjatlar va hujjat ko'ruvchisi hamma uchun ochiq (ro'yxatdan
  // o'tishdagi va rozilik oynasidagi hujjat havolalari ham).
  final public = under(Routes.legalPrefix) || under(Routes.docViewer);

  if (!introDone) return path == Routes.splash ? null : Routes.splash;

  if (session.status == AuthStatus.unknown) {
    return path == Routes.splash ? null : Routes.splash;
  }

  final user = session.user;
  if (session.status == AuthStatus.signedOut || user == null) {
    if (under(Routes.welcome) || public || path == Routes.pending || under('/guest')) return null;
    // 2026-11-18: ko'p foydalanuvchi yangi — avval "Hisob yaratish / Kirish".
    return Routes.welcome;
  }

  if (user.appRole == AppRole.staff) {
    return path == Routes.useWeb || public ? null : Routes.useWeb;
  }

  if (consentRequired) {
    // Web ConsentGate kabi: qo'ng'iroq, chat, Tezkor advokat va shoshilinch
    // yordam (SOS, web `/portal/client/sos`) ekranlari bloklanmaydi —
    // shoshilinch yordam to'xtab qolmasin.
    final exempt =
        path == Routes.consents ||
        public ||
        under(Routes.call) ||
        under(Routes.meetingJoinPath) ||
        under(Routes.clientChats) ||
        under(Routes.sellerChats) ||
        (user.isClient && (under(Routes.urgent) || under(Routes.sos)));
    return exempt ? null : Routes.consents;
  }

  final home = user.isSeller ? Routes.cabinet : Routes.clientHome;
  if (path == Routes.splash ||
      under('/auth') ||
      path == Routes.useWeb ||
      path == Routes.consents ||
      path == Routes.pending) {
    return home;
  }
  if (under('/guest')) return user.isSeller ? home : Routes.ai;

  if (user.isSeller) {
    if (under('/c')) return home;
    if (session.sellerLimited && !sellerLimitedAllows(path, user.appRole)) return Routes.cabinet;
    final page = sellerPageIdOf(path);
    final web = sellerWebPathOf(path, user.appRole);
    if ((page != null && session.policy.hides(page)) || (web != null && session.policy.hidesRoute(web))) {
      return under(Routes.sellerRequests) ? Routes.sellerRequests : Routes.cabinet;
    }
    if (under(Routes.sellerChats) && session.seller != null && !session.seller!.secureChat) return Routes.cabinet;
    // "Hujjat shablonlari" — yurist kutubxonasi (web `/portal/lawyer/documents`; advokatda yo'q).
    if (under(Routes.sellerTemplates) && user.appRole != AppRole.lawyer) return Routes.cabinet;
    // "Tashkilot" — advokat tashkiloti egasi (web `/portal/advocate/organization`; yuristda yo'q).
    if (under(Routes.organizations) && user.appRole != AppRole.advocate) return Routes.cabinet;
    if (under(Routes.meetings) && !meetingsOpenFor(session)) return Routes.cabinet;
  } else {
    if (under('/s')) return home;
  }
  return null;
}

/// Tasdiqlanmagan advokat/yurist ochishi mumkin bo'lgan yo'llar
/// (web: dashboard, profile, notifications, support; yurist uchun xizmatlar
/// ham). "Mijozlardan hujjatlar" (`/s/doc-requests`) bu
/// ro'yxatda yo'q — tasdiqlanmagan hisob mijozdan hujjat so'ramaydi. TH AI
/// (`/s/ai`, web `PENDING_ALLOWED` da AI yo'q) va "Natijalarim"
/// (`/s/results` — tasdiqlanmagan hisobda kartalari ham, so'rovlari ham yo'q)
/// ham yo'q — bosh sahifaga qaytadi.
///
/// "Xizmatlarim" 2026-11-21 dan pastki menyu bo'limi — u qulflanmaydi (faqat
/// Buyurtmalar va Xabarlar qulf), shuning uchun advokatga ham ochiq: sahifa
/// tasdiqlanmagan advokatga "tasdiq kutilmoqda" ko'rinishini chizadi va
/// hech qanday so'rov yubormaydi (`ServicesScreen`); yurist — avvalgidek
/// xizmatlarini tanlaydi.
///
/// Ish joyi bo'limlari (2026-11-23: Mijozlar, Kalendar, Vazifalar, Fayllar,
/// Shablonlar, Uchrashuvlar, Tashkilot) bu ro'yxatda yo'q (web
/// `PENDING_ALLOWED`). Uchrashuvga taklif bo'yicha qo'shilish (`/calls/join`)
/// va "Xato va takliflar" (`/support/new?kind=feedback`) — ochiq.
bool sellerLimitedAllows(String path, AppRole role) {
  bool under(String prefix) => path == prefix || path.startsWith('$prefix/');
  return under(Routes.cabinet) ||
      under(Routes.call) ||
      under(Routes.meetingJoinPath) ||
      under(Routes.onboarding) ||
      under(Routes.sellerProfile) ||
      under(Routes.notifications) ||
      under(Routes.support) ||
      under('/settings') ||
      under(Routes.legalPrefix) ||
      under(Routes.docViewer) ||
      // Web'da bular profil sahifasining ichida (pending'da ochiq):
      // ish vaqti, advokatlik guvohnomasi, tajriba va yutuqlar.
      under(Routes.availability) ||
      under(Routes.license) ||
      under(Routes.achievements) ||
      under(Routes.experience) ||
      under(Routes.services) ||
      // "Uchrashuv yozuvlari" (2026-11-21): qo'ng'iroqlar cheklangan rejimda ham
      // ishlaydi — yozuv ham shu telefonda; sahifa tarmoqqa so'rov yubormaydi.
      under(Routes.recordings) ||
      // "Skanerlarim" va skanerdan keyingi ko'rib chiqish (2026-11-21): fayllar
      // faqat telefonda, hech narsa yuklanmaydi.
      under(Routes.scans);
}

/// "Buyurtmalar" tabining eski bo'lim havolalari (2026-11-21): Tezkor
/// so'rovlar va hujjat so'rovlari endi alohida sahifalar —
/// `/s/requests?section=urgent|documents` (bildirishnoma, Siri, eski
/// kabinet) o'sha sahifaga yo'naltiriladi. Qolgan qiymatlar (`offers`,
/// `orders`, `new`, `active`, `done`) — tabning o'z filtri: null.
///
/// `app_router.dart` dagi "Buyurtmalar" yo'lining `redirect` i; yangi manzil
/// keyin [appRedirect] dan o'tadi (rol siyosati yashirgan sahifa —
/// Buyurtmalar tabi, tasdiqlanmagan hisob — bosh sahifa).
String? sellerSectionRedirect(Uri uri) {
  if (uri.path != Routes.sellerRequests) return null;
  return switch (uri.queryParameters['section']) {
    Routes.sectionUrgent => Routes.sellerUrgentList,
    Routes.sectionDocuments => Routes.sellerDocumentsList,
    _ => null,
  };
}

/// Advokat yo'lining backend `page_id` si (rol siyosati uchun). Tezkor
/// so'rovlar va hujjat so'rovlari — ro'yxat sahifasi ham, bitta so'rov ham.
String? sellerPageIdOf(String path) {
  bool under(String prefix) => path == prefix || path.startsWith('$prefix/');
  if (under('/s/requests/offers')) return PageIds.opportunities;
  if (under(Routes.sellerUrgentList)) return PageIds.urgentJobs;
  if (under(Routes.sellerDocumentsList)) return PageIds.lawyerDocumentRequests;
  if (under(Routes.cases)) return PageIds.lawyerWorks;
  if (under(Routes.organizations)) return PageIds.organization;
  return null;
}

/// Advokat yo'lining web portal yo'li — `/me/navigation` `hidden_routes`
/// prefikslari bilan solishtirish uchun (2026-11-23; web portal papkalari va
/// `roleNav.ts` `PAGE_ROUTES`): `/s/clients/<id>` → `/portal/advocate/clients/<id>`
/// (yuristda `/portal/lawyer/...`). Pastki menyu ildizlari (yo'naltirib
/// bo'lmaydi), profil ichki sahifalari va web'da yo'q sahifalar — null.
String? sellerWebPathOf(String path, AppRole role) {
  final segment = role == AppRole.lawyer ? 'lawyer' : 'advocate';
  for (final (mobile, web) in _webPages) {
    if (path == mobile || path.startsWith('$mobile/')) {
      return '/portal/$segment/$web${path.substring(mobile.length)}';
    }
  }
  return null;
}

/// Ilova sahifasi → web portal sahifasi (`/portal/<advocate|lawyer>/` dan keyin).
const _webPages = [
  (Routes.sellerClients, 'clients'),
  (Routes.sellerCalendar, 'calendar'),
  (Routes.sellerTasks, 'tasks'),
  (Routes.sellerFiles, 'files'),
  (Routes.sellerTemplates, 'documents'),
  (Routes.meetings, 'meetings'),
  (Routes.organizations, 'organization'),
  (Routes.cases, 'cases'),
  (Routes.sellerUrgentList, 'urgent'),
  (Routes.sellerDocumentsList, 'document-requests'),
  ('/s/requests/offers', 'opportunities'),
];
