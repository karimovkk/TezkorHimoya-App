import 'package:tezkor_himoya_app/core/doc_requests/doc_request_events.dart';
import 'package:tezkor_himoya_app/core/network/json_read.dart';
import 'package:tezkor_himoya_app/core/router/redirect.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/session/call_permissions.dart';
import 'package:tezkor_himoya_app/core/session/role_policy.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';

import '../data/models/notification_category.dart';
import '../data/models/notification_item.dart';

final _reviewEvent = RegExp(r'^marketplace[._]cancellation_review(?:_|$)');
final _marketplaceDotted = RegExp(r'^marketplace[._]');

/// Advokatdan javob kutadigan hodisalar (yangi so'rov, biriktirish) — `order_id`
/// siz kelsa "Yangi" filtri.
const _sellerAnswerEvents = {'marketplace_request_sent', 'order_created', 'order_assigned', 'new_order'};

/// `marketplace.assignment_*` (biriktirish: yangi, eslatma).
final _sellerAssignment = RegExp(r'^marketplace\.assignment_');
final _docRequestInUrl = RegExp(r'/document-requests/([^/?#]+)', caseSensitive: false);
final _sellerReview = RegExp(r'^marketplace[._](advocate_license|advocate_practice|achievement|experience)_');

/// Vazifa hodisalari (`task_*`, `task.*`, `tasks.*`; backend nomi hali e'lon
/// qilinmagan — 2026-11-23).
final _taskEvent = RegExp(r'^tasks?[._]');

/// Javobsiz qo'ng'iroq (`call_missed`, `call.missed`).
final _missedCall = RegExp(r'^call[._]missed');

/// Javob berilmagan uchrashuv davom etmoqda (MOBILE §7.3).
const _meetingInProgress = 'meeting_in_progress';

/// Buyurtma boshqa advokatga o'tkazildi (`marketplace.assignment_revoked`,
/// pastki chiziqli nusxasi ham).
final _assignmentRevoked = RegExp(r'^marketplace[._]assignment_revoked$');

/// Matnga o'girish tugadi (backend STT 2026-11-23, §5): `transcription.ready`
/// yoki `transcription.failed`; `data.source_type` — manba.
const _transcriptionEvents = {'transcription.ready', 'transcription.failed'};

/// Bildirishnoma ochadigan ekran (rolga mos `Routes`), null — ochadigan
/// sahifa yo'q. Hisob ocholmaydigan sahifaga havola berilmaydi (web
/// `notifLink` + `isPathHidden`): yo'l routerning o'z qoidasi
/// ([appRedirect]) bilan tekshiriladi — rol siyosatida yashirin sahifa,
/// tasdiqlanmagan advokatga yopiq bo'lim yoki `secure_chat` yopiq chat
/// havola bo'lmaydi.
String? notificationRoute(NotificationItem n, SessionState session) {
  final user = session.user;
  if (user == null) return null;
  final seller = user.isSeller;
  final chatAllowed = !seller || (session.seller?.secureChat ?? !session.sellerLimited);
  final route = notificationRouteFor(
    n,
    isSeller: seller,
    chatAllowed: chatAllowed,
    policy: session.policy,
    meetingsOpen: meetingsOpenFor(session),
  );
  if (route == null) return null;
  final path = route.split('?').first;
  return appRedirect(session: session, consentRequired: false, path: path) == null ? route : null;
}

/// [notificationRoute] ning sof qismi (test uchun): web `rawNotifLink`,
/// mobil yo'llarga moslangan. Ilovada yo'q sahifalar (shikoyatlar,
/// reklama) va ko'rsatilmaydigan bo'lim ([NotificationCategory.hidden]) uchun null. [meetingsOpen] — advokatning "Uchrashuvlar" bo'limi
/// ochiq ([meetingsOpenFor]): javobsiz qo'ng'iroq (xonasiz) shu yerga.
String? notificationRouteFor(
  NotificationItem n, {
  required bool isSeller,
  required bool chatAllowed,
  required RolePolicyState policy,
  bool meetingsOpen = false,
}) {
  if (n.category == NotificationCategory.hidden) return null;
  final data = n.data;
  final event = n.event;
  String id(String key) => str(data[key]).trim();
  final roomId = id('room_id');
  final orderId = id('order_id');

  // Uchrashuvga taklif (2026-11-23) → taklif bo'yicha qo'shilish sahifasi
  // (join-token): xona a'zosi bo'lmasa ham, chat yopiq bo'lsa ham.
  if (event == 'meeting_invite' && roomId.isNotEmpty && id('call_id').isNotEmpty) {
    return Routes.meetingJoin(roomId, id('call_id'));
  }

  // Javob berilmagan uchrashuv hali davom etmoqda (MOBILE §7.3: taklif ochiq
  // qoladi) → qo'shilish sahifasi. `data` kalitlari hujjatlanmagan (backend
  // savoli 7) — xona va qo'ng'iroq id'si bo'lsagina; bo'lmasa advokatga
  // «Uchrashuvlar» (ochiq bo'lsa), qolganlarga havola yo'q.
  if (event == _meetingInProgress) {
    final callId = id('call_id').isNotEmpty ? id('call_id') : str(dict(data['call'])['id']).trim();
    if (roomId.isNotEmpty && callId.isNotEmpty) return Routes.meetingJoin(roomId, callId);
    return isSeller && meetingsOpen ? Routes.meetings : null;
  }

  // Matnga o'girish tugadi (§6 "Push handling"): qo'ng'iroq yozuvi — o'sha
  // chat va ustida qo'ng'iroq matni (`?transcript=`); fayl — "Fayllar"
  // (`?file=` — o'sha fayl). Faqat advokat va yurist (mijozga bu hodisa kelmaydi).
  if (_transcriptionEvents.contains(event)) {
    if (!isSeller) return null;
    switch (id('source_type')) {
      case 'call_recording':
        final callId = id('call_id');
        if (!chatAllowed || roomId.isEmpty || callId.isEmpty) return null;
        return '${Routes.chatFor(seller: true, roomId: roomId)}?transcript=${Uri.encodeQueryComponent(callId)}';
      case 'workspace_file':
        final fileId = id('file_id');
        return fileId.isEmpty ? Routes.sellerFiles : '${Routes.sellerFiles}?file=${Uri.encodeQueryComponent(fileId)}';
    }
    return null;
  }

  // Buyurtma boshqa advokatga o'tdi (MOBILE §8, egasi qarori 8 — tavsiya):
  // yo'qolgan buyurtma sahifasi ochilmaydi, "Buyurtmalar" ning "Yangi" filtri.
  if (isSeller && _assignmentRevoked.hasMatch(event)) return Routes.sellerRequestsAt(Routes.sectionNew);

  // Chat xabari, qo'ng'iroqsiz uchrashuv taklifi yoki chat bo'limidagi xona → o'sha xona.
  if (roomId.isNotEmpty &&
      (event == 'secure_chat_message' || event == 'meeting_invite' || n.category == NotificationCategory.chat)) {
    if (!chatAllowed) return null;
    return Routes.chatFor(seller: isSeller, roomId: roomId);
  }

  // Yordam xizmati murojaati → o'sha suhbat, id bo'lmasa — yordam markazi
  // (web: `/support?ticket=<id>`).
  if (event.startsWith('support.')) {
    final ticketId = _supportTicketId(data);
    return ticketId.isNotEmpty ? Routes.supportTicket(ticketId) : Routes.support;
  }
  // Mijoz shikoyatlari — ilovada sahifasi yo'q.
  if (event.startsWith('quality_complaint.') && !isSeller) return null;
  // Advokat: guvohnoma, yutuq va tajriba tekshiruvi (qaror, izoh, dastur tahlili) → o'z sahifasi.
  final reviewPage = isSeller ? _sellerReviewPage(event) : null;
  if (reviewPage != null) return reviewPage;

  // ID siz advokat havolasi (2026-11-21, v3): "Buyurtmalar" tabining mos
  // filtri — javob kutadigan hodisa (yangi so'rov, biriktirish) — "Yangi",
  // qolgani — "Faol" (web: marketplace buyurtmalari ro'yxati); Tezkor va
  // hujjat so'rovlari — o'z ro'yxat sahifalari (menyu ustida ochiladi,
  // "orqaga" bildirishnomalarga qaytadi).
  final sellerOrders = Routes.sellerRequestsAt(
    _sellerAnswerEvents.contains(event) || _sellerAssignment.hasMatch(event) ? Routes.sectionNew : Routes.sectionActive,
  );
  String sellerOrder() => orderId.isNotEmpty ? Routes.sellerOrder(orderId) : sellerOrders;
  String clientOrder() => orderId.isNotEmpty ? Routes.order(orderId) : Routes.orders;

  // Bekor qilishni ko'rib chiqish → buyurtmaning o'zi.
  if (_reviewEvent.hasMatch(event)) return isSeller ? sellerOrder() : clientOrder();
  // Sotuvchiga biriktirilgan marketplace buyurtmasi → o'sha buyurtma.
  if (isSeller && _marketplaceDotted.hasMatch(event) && orderId.isNotEmpty) return Routes.sellerOrder(orderId);
  if (event.startsWith('marketplace_')) {
    if (isSeller) return sellerOrders;
    if (event == 'marketplace_request_approved' && roomId.isNotEmpty && chatAllowed) {
      return Routes.chatFor(seller: false, roomId: roomId);
    }
    return clientOrder();
  }
  // Sotuvchining reklama sahifasi ilovada yo'q.
  if (isSeller && event.startsWith('promotion.')) return null;
  // Kalendar eslatmasi (sud majlisi, muddat; 2026-11-23) → Kalendar, voqea kuni
  // tanlangan (`starts_at`, telefon vaqti bo'yicha). Mijozda — bo'limiga qarab.
  if (isSeller && event.startsWith('calendar_event')) {
    return Routes.sellerCalendarAt(day: _dayOf(dateOf(pick(data, const ['starts_at', 'start_at']))));
  }
  // Vazifa (muddat, biriktirish; 2026-11-23) → Vazifalar, id bo'lsa — o'sha vazifa.
  if (isSeller && _taskEvent.hasMatch(event)) {
    return Routes.sellerTasksAt(focus: id('task_id'));
  }

  // Mijozga: hujjatni o'zi to'ldirishni davom ettirasizmi?
  if (event == 'document_constructor_continue_prompt' && !isSeller) {
    final fromUrl = _docRequestInUrl.firstMatch(str(data['constructor_continue_url']))?.group(1) ?? '';
    final docId = id('document_request_id').isNotEmpty ? id('document_request_id') : fromUrl;
    return docId.isNotEmpty ? Routes.documentRequest(docId) : Routes.documentRequests;
  }

  // Tezkor advokat: yozuv (`record_id`, bo'lmasa `request_id`) bo'lsa o'sha so'rov, bo'lmasa ro'yxat.
  if (event.startsWith('urgent_advokat.')) {
    final recordId = id('record_id').isNotEmpty ? id('record_id') : id('request_id');
    if (isSeller) {
      if (policy.hides(PageIds.urgentJobs)) return null;
      return recordId.isNotEmpty ? Routes.sellerUrgent(recordId) : Routes.sellerUrgentList;
    }
    return recordId.isNotEmpty ? Routes.urgentRequest(recordId) : Routes.urgentRequests;
  }

  // "Mijozdan hujjat so'rash" (2026-11-21; hodisa nomi backenddan hali
  // kelmagan — `DocRequestEvents`): mijoz — o'sha so'rov (`?focus=`) yoki
  // ro'yxat, advokat — so'ralgan hujjatlar sahifasi. Shablon hujjatlari
  // (`document_request_*`) bu yerga tushmaydi.
  if (DocRequestEvents.isWorkspaceEvent(event, data)) {
    final docId = DocRequestEvents.requestIdOf(data);
    return isSeller ? Routes.sellerDocRequestsFor(focus: docId) : Routes.requestedDoc(docId);
  }

  switch (n.category) {
    // `order_*` hodisalari marketplace buyurtmalari haqida (`order_id`).
    case NotificationCategory.orders:
      return isSeller ? sellerOrder() : clientOrder();
    case NotificationCategory.documents:
      if (isSeller) {
        return policy.hides(PageIds.lawyerDocumentRequests) ? null : Routes.sellerDocumentsList;
      }
      final docId = id('document_request_id');
      return docId.isNotEmpty ? Routes.documentRequest(docId) : Routes.documentRequests;
    case NotificationCategory.chat:
      // Javobsiz qo'ng'iroq (xonasiz) — advokatda "Uchrashuvlar" (qo'ng'iroqlar tarixi shu yerda).
      if (isSeller && meetingsOpen && _missedCall.hasMatch(event)) return Routes.meetings;
      if (!chatAllowed) return null;
      return isSeller ? Routes.sellerChats : Routes.clientChats;
    case NotificationCategory.system:
    case NotificationCategory.hidden:
      return null;
  }
}

/// Advokatning tekshiruv hodisasi (2026-11-21) → sahifasi: guvohnoma
/// (`marketplace.advocate_license_*`, `..._practice_*`), yutuqlar
/// (`marketplace.achievement_*`), tajriba (`marketplace.experience_*`);
/// boshqasi — null.
String? _sellerReviewPage(String event) => switch (_sellerReview.firstMatch(event)?.group(1)) {
  'advocate_license' || 'advocate_practice' => Routes.license,
  'achievement' => Routes.achievements,
  'experience' => Routes.experience,
  _ => null,
};

/// Voqea kuni `YYYY-MM-DD` (telefon vaqti bo'yicha; '' — sana yo'q).
String _dayOf(DateTime? at) {
  if (at == null) return '';
  final d = at.toLocal();
  String two(int v) => v.toString().padLeft(2, '0');
  return '${d.year.toString().padLeft(4, '0')}-${two(d.month)}-${two(d.day)}';
}

/// Yordam hodisasidagi murojaat id si: `ticket_id`, `ticket.id` yoki
/// `message.ticket_id` ('' — yo'q).
String _supportTicketId(Map<String, dynamic> data) {
  for (final v in [data['ticket_id'], dict(data['ticket'])['id'], dict(data['message'])['ticket_id']]) {
    final id = str(v).trim();
    if (id.isNotEmpty) return id;
  }
  return '';
}
