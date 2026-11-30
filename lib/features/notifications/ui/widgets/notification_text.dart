import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/l10n/server_text.dart';
import 'package:tezkor_himoya_app/core/network/json_read.dart';

import '../../data/models/notification_item.dart';
import '../../logic/notification_template.dart';
import 'notification_labels.dart';

/// Ekrandagi sarlavha va matn (web `useNotifText`): hodisaning tarjima
/// qilingan shabloni bo'lsa — u (o'zgaruvchilar `data` dan), bo'lmasa
/// serverning o'z matni (faqat o'zbekcha keladi). Bloklangan chat xabari
/// haqidagi bildirishnomada matn o'rniga "moderatsiyaga yuborildi".
///
/// Backend matni ilova yozuvida ([serverTextIn], kirill / yangi lotin):
/// server sarlavhasi va matni hamda shablonga qo'yiladigan xizmat, hujjat,
/// bosqich nomlari. Odam yozgan matn (chat xabari — u bildirishnoma matni
/// bo'lib keladi), ism va ish raqami o'girilmaydi.
({String title, String body}) notificationText(AppLocalizations l, NotificationItem n) {
  String server(String text) => serverTextIn(l, text);
  final userBody = _userTextEvent.hasMatch(n.event.trim().toLowerCase());
  final raw = NotificationTemplateVars.of(n.data, n.title, n.body, l: l);
  final v = raw.serverTexts(server, userBody: userBody);
  // Javobsiz qo'ng'iroq (MOBILE §7.3, `data {call_id, room_id, call_type,
  // caller_user_id, caller_name}`): chaqiruvchi ismi bo'lsagina shablon matni,
  // bo'lmasa — serverniki (ism o'rniga server matni qo'yilmasin).
  final caller = str(n.data['caller_name']).trim();
  final missedBody = caller.isEmpty
      ? null
      : (str(n.data['call_type']).trim().toLowerCase() == 'video'
            ? l.notificationsEvCallMissedBodyVideo(caller)
            : l.notificationsEvCallMissedBodyAudio(caller));
  final status = v.status.isEmpty ? '—' : notificationOrderStatusLabel(l, v.status);
  final chatBody = n.event == 'secure_chat_message' && n.data['is_blocked'] == true
      ? l.notificationsChatBlocked
      : raw.body;
  // Matnga o'girish (backend STT 2026-11-23): matn yo'q — faqat manba.
  final callSource = str(n.data['source_type']).trim() == 'call_recording';
  final (String, String?)? t = switch (n.event) {
    'marketplace_request_rejected' => (
      l.notificationsEvServiceRequestRejectedTitle,
      l.notificationsEvServiceRequestRejectedBody(v.service),
    ),
    'marketplace_order_new' => (
      l.notificationsEvMarketplaceNewOrderTitle,
      l.notificationsEvMarketplaceNewOrderBody(v.body),
    ),
    'marketplace_request_approved' => (
      l.notificationsEvServiceRequestApprovedTitle,
      l.notificationsEvServiceRequestApprovedBody(v.service),
    ),
    'marketplace_request_sent' => (
      l.notificationsEvServiceRequestSentTitle,
      l.notificationsEvServiceRequestSentBody(v.service),
    ),
    'order_created' => (
      l.notificationsEvOrderCreatedTitle,
      l.notificationsEvOrderCreatedBody(v.service, v.order, status),
    ),
    'order_assigned' => (l.notificationsEvOrderAssignedTitle, l.notificationsEvOrderAssignedBody(v.service, v.order)),
    'order_accepted' => (l.notificationsEvOrderAcceptedTitle, l.notificationsEvOrderAcceptedBody(v.order)),
    'order_declined' => (l.notificationsEvOrderDeclinedTitle, l.notificationsEvOrderDeclinedBody(v.order)),
    'order_status_changed' => (
      l.notificationsEvOrderStatusChangedTitle,
      l.notificationsEvOrderStatusChangedBody(v.order, status),
    ),
    'document_request_created' => (
      l.notificationsEvDocumentRequestCreatedTitle,
      l.notificationsEvDocumentRequestCreatedBody(v.doc, status),
    ),
    'document_request_file_ready' => (
      l.notificationsEvDocumentRequestFileReadyTitle,
      l.notificationsEvDocumentRequestFileReadyBody(v.doc),
    ),
    'contract_signature_otp' => (l.notificationsEvContractSignatureOtpTitle, l.notificationsEvContractSignatureOtpBody),
    'secure_chat_message' => (l.notificationsEvSecureChatMessageTitle, chatBody),
    'meeting_invite' => (l.notificationsEvMeetingInviteTitle, l.notificationsEvMeetingInviteBody(v.caller)),
    'call_missed' || 'call.missed' => (l.notificationsEvCallMissedTitle, missedBody),
    // Javob berilmagan uchrashuv davom etmoqda (MOBILE §7.3) — "Qo'shilish" qatorda.
    'meeting_in_progress' => (l.notificationsEvMeetingInProgressTitle, l.notificationsEvMeetingInProgressBody),
    // Buyurtma boshqa advokatga o'tdi (MOBILE §8) — javob berish shart emas.
    'marketplace.assignment_revoked' ||
    'marketplace_assignment_revoked' => (l.newOrderLiveReassigned, l.newOrderRevokedText),
    'calendar_event_created' => (
      l.notificationsEvCalendarEventCreatedTitle,
      l.notificationsEvCalendarEventCreatedBody(v.eventTitle),
    ),
    'calendar_event_updated' => (
      l.notificationsEvCalendarEventUpdatedTitle,
      l.notificationsEvCalendarEventUpdatedBody(v.eventTitle, status),
    ),
    // Faqat sarlavha shabloni bor — matn serverniki.
    'urgent_advokat.group_assigned' => (l.notificationsEvUrgentAdvokatGroupAssignedTitle, null),
    // Express qo'ng'iroq ulanmadi, so'rov navbatga qaytdi (2026-11-23, BACKEND_FIXES_LIVE). Server sarlavhasi
    // faqat o'zbekcha va ikki xil: "Advokat javob bermadi" yoki (mijoz yopgan) "Qo'ng'iroq bekor qilindi".
    'urgent_advokat.express_call_unanswered' => (
      n.title.toLowerCase().contains('bekor') ? l.urgentHeadCallCancelled : l.urgentHeadUnanswered,
      l.urgentHintBackToPool,
    ),
    'sos_request' => (l.notificationsEvSosRequestTitle, l.notificationsEvSosRequestBody(v.sos)),
    'seller_register_approved' => (
      l.notificationsEvSellerRegisterApprovedTitle,
      l.notificationsEvSellerRegisterApprovedBody,
    ),
    'seller_register_rejected' => (
      l.notificationsEvSellerRegisterRejectedTitle,
      l.notificationsEvSellerRegisterRejectedBody(v.reason),
    ),
    'transcription.ready' =>
      callSource
          ? (l.notificationsEvTranscriptionCallReadyTitle, l.notificationsEvTranscriptionCallReadyBody)
          : (l.notificationsEvTranscriptionFileReadyTitle, l.notificationsEvTranscriptionFileReadyBody),
    'transcription.failed' => (
      callSource ? l.notificationsEvTranscriptionCallFailedTitle : l.notificationsEvTranscriptionFileFailedTitle,
      l.notificationsEvTranscriptionFailedBody,
    ),
    _ => null,
  };
  final serverBody = userBody ? n.body : server(n.body);
  if (t == null) return (title: server(n.title), body: serverBody);
  final body = t.$2;
  return (title: tidyTemplate(t.$1), body: body == null ? serverBody : tidyTemplate(body));
}

/// Matni odam yozgan xabar bo'lgan hodisalar (chat va murojaat xabarlari).
final _userTextEvent = RegExp(r'^(secure_chat|chat|message)|^support[._].*message');
