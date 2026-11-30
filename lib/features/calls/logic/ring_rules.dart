import 'package:tezkor_himoya_app/core/network/json_read.dart';
import 'package:tezkor_himoya_app/features/calls/data/models/call_info.dart';
import 'package:tezkor_himoya_app/features/calls/data/models/call_participant.dart';
import 'package:tezkor_himoya_app/features/calls/data/models/incoming_call.dart';
import 'package:tezkor_himoya_app/features/calls/data/models/invited_call.dart';

/// Jiringlash qanday tugadi.
enum RingEndReason {
  /// Shu qurilmada qabul qilindi.
  accepted,

  /// Shu qurilmada rad etildi.
  declined,

  /// [RingRules.ringTimeout] davomida javob bo'lmadi — javobsiz qo'ng'iroq:
  /// mahalliy 60 s taymer yoki backend (2026-11-21, MOBILE §7.3) taklifni
  /// `missed` deb yopdi.
  missed,

  /// Men javob bermasdan qo'ng'iroq tugadi (chaqiruvchi qo'ydi, bekor
  /// qilindi, muddati o'tdi) — bu ham javobsiz qo'ng'iroq.
  cancelled,

  /// Boshqa qurilmada qabul qilindi (mening holatim `joined`/`left`).
  answeredElsewhere,

  /// Boshqa qurilmada rad etildi.
  declinedElsewhere,

  /// Sabab noma'lum: taklif olib tashlandi, hisob almashdi, sahifa yopildi.
  gone;

  /// Javobsiz qo'ng'iroq yozuvi qoladi ("Javobsiz qo'ng'iroq — X").
  bool get isMissed => this == missed || this == cancelled;
}

/// Kiruvchi qo'ng'iroq qoidalari (sof funksiyalar).
///
/// Web: `components/portal/IncomingCallWatcher.tsx` (RING_EVENTS,
/// SETTLE_EVENTS, CALL_OVER, OUT_OF_CALL, cardDone, eventDone, onEvent),
/// `lib/services/support.ts` (`supportEventOf`, `callOf`).
abstract final class RingRules {
  /// Jiringlash (va chaqiruvchining kutishi) shuncha davom etadi — telefon
  /// kabi (egasi qarori 2026-11-21: 60 s). Keyin — javobsiz qo'ng'iroq.
  /// Backend ham 60 s da 1:1 qo'ng'iroqni o'zi tugatadi (taklif `missed`,
  /// `call.ended`, `call_missed` bildirishnomasi — MOBILE §7.3); mahalliy
  /// taymer — zaxira.
  static const ringTimeout = Duration(seconds: 60);

  /// Ikki kishilik qo'ng'iroqda suhbatdosh rad etdi: "Rad etildi" shuncha
  /// ko'rinadi, keyin qo'ng'iroq tugatiladi.
  static const declinedShow = Duration(seconds: 2);

  /// Bir xil payload, ikki nom (production `call.incoming` yuboradi).
  static const ringEvents = {'call.incoming', 'call.invited'};

  /// Jiringlaydigan qo'ng'iroq holatlari: chat kabi `ringing` ham jonli (web
  /// `SecureChat`, `ChatCall.liveStatuses`); holat yo'q — faol. Avval faqat
  /// `active` olinardi — backend yangi qo'ng'iroqni `ringing` desa, u faqat
  /// chatning o'zida ko'rinardi.
  static const liveStatuses = {'active', 'ringing'};

  /// Taklifsiz qo'ng'iroqni bilvosita belgidan topish ([hintOf]): avval shuncha
  /// kutiladi — asosiy belgi (`call.incoming`) yetib kelsa, jiringlashni (va
  /// uning turini) u beradi, ortiqcha `GET call` yuborilmaydi.
  static const hintDelay = Duration(milliseconds: 1500);

  /// Bilvosita belgidagi qo'ng'iroq shundan eski bo'lsa jiringlamaydi
  /// (chaqiruvchi 60 s da "Javob bermadi" bilan tugatadi; zaxira — soat farqi).
  static const hintFreshFor = Duration(minutes: 2);

  /// Backend qo'ng'iroq boshlanganda xonaga yozadigan havola (web
  /// `CALL_LINK_RE`, `chatFilter.ts`): `/secure-chats/<xona>/calls/<qo'ng'iroq>/join`.
  static final _callLink = RegExp(r'/secure-chats/([^/\s?#]+)/calls/([^/\s?#]+)/join');

  /// Operator yordam suhbatidan qo'ng'iroq qildi.
  static const supportCallEvent = 'support.call_created';

  /// Jiringlashni hal qilishi mumkin bo'lgan hodisalar.
  static const settleEvents = {
    'call.ended',
    'call.updated',
    'call.participant_joined',
    'call.participant_left',
    'call.participant_removed',
    'call.participant_updated',
  };

  /// `GET /calls/invited` ni qayta so'rash uchun "xavfsizlik to'ri" hodisalari.
  static const inviteNudges = {
    'document_request.meeting_created',
    'urgent_advokat.meeting_created',
    'urgent_advokat.express_call_started',
  };

  static const callOver = {'ended', 'cancelled', 'expired', 'completed', 'missed'};
  static const outOfCall = {'left', 'declined', 'removed', 'kicked'};

  /// Bu holatda men qo'ng'iroqning o'zidaman — jiringlamaydi.
  static const _notRingable = {'host', 'joined', 'left', 'declined', 'removed'};

  static const _selfStatus = {
    'call.participant_joined': 'joined',
    'call.participant_left': 'left',
    'call.participant_removed': 'removed',
  };

  /// Jiringlash tugadimi: qo'ng'iroq tugagan yoki mening holatim endi
  /// `invited` emas ([resume] — qayta qo'shilish taklifi uchun).
  static bool done(String callStatus, String mine, {bool resume = false}) {
    if (callOver.contains(callStatus.trim().toLowerCase())) return true;
    final own = mine.trim().toLowerCase();
    return resume ? outOfCall.contains(own) : own.isNotEmpty && own != 'invited';
  }

  /// Tugagan jiringlashning sababi ([done] true bo'lganda): avval mening
  /// holatim (boshqa qurilmada javob/rad), keyin qo'ng'iroq holati (men
  /// javob bermasdan tugadi — javobsiz).
  static RingEndReason endReason(String callStatus, String mine) {
    final own = mine.trim().toLowerCase();
    if (own == 'joined' || own == 'host' || own == 'left') return RingEndReason.answeredElsewhere;
    if (own == 'declined') return RingEndReason.declinedElsewhere;
    if (own == 'removed' || own == 'kicked') return RingEndReason.gone;
    // Backend mening taklifimni 60 s dan keyin javobsiz deb yopdi (MOBILE
    // §7.3) — shu qurilmada ham javobsiz, vaqt tugagan (`MissedCall.timedOut`).
    if (own == 'missed') return RingEndReason.missed;
    if (callOver.contains(callStatus.trim().toLowerCase())) return RingEndReason.cancelled;
    return RingEndReason.gone;
  }

  /// `GET /calls/invited` qatori: bu taklif endi kutilmayapti (qo'ng'iroq
  /// tugagan yoki men qabul qildim/rad etdim — boshqa qurilmada ham).
  static bool inviteDone(InvitedCall c) => done(c.callStatus, c.status);

  /// [inviteDone] qatorining sababi.
  static RingEndReason inviteEndReason(InvitedCall c) => endReason(c.callStatus, c.status);

  /// Men `GET call` ishtirokchilar ro'yxatida taklif qilinganman (`invited`).
  static bool invitedIn(CallInfo info, String me) =>
      me.isNotEmpty && info.participants.any((p) => p.userId == me && p.status == 'invited');

  /// Holat jonli: [liveStatuses] yoki bo'sh (holat aytilmagan).
  static bool isLiveStatus(String? status) {
    final s = (status ?? '').trim().toLowerCase();
    return s.isEmpty || liveStatuses.contains(s);
  }

  /// Uchrashuvga taklifmi (yoki oddiy qo'ng'iroqmi): men taklif qilinganman VA
  /// qo'ng'iroqda mendan va chaqiruvchidan (tashkilotchidan) boshqa ham odam bor.
  ///
  /// Ikki kishilik qo'ng'iroq — chat, Tezkor navbatchi advokat, hujjat
  /// uchrashuvi — oddiy qo'ng'iroq ("Audio qo'ng'iroq", "Xabar" bilan): ilova
  /// chat qo'ng'irog'ida suhbatdoshni `participant_user_ids` bilan taklif
  /// qiladi (aks holda backend unga jiringlash yubormaydi), shuning uchun
  /// "men `invited`" yolg'iz uchrashuv belgisi emas (avval web `inviteKind`
  /// qoidasi edi). Xona a'zosi bo'lmagan taklif (`GET call` 403) — bu yerda
  /// emas: uni kuzatuvchi va jiringlash tekshiruvi uchrashuv deb belgilaydi.
  static bool meetingIn(Iterable<CallParticipant> parts, String me, {String callerUserId = ''}) {
    if (me.isEmpty) return false;
    var invited = false;
    var others = false;
    for (final p in parts) {
      if (p.userId.isEmpty) continue;
      if (p.userId == me) {
        invited = invited || p.status == 'invited';
      } else if (p.userId != callerUserId && !p.isHost) {
        others = true;
      }
    }
    return invited && others;
  }

  /// [meetingIn] — `GET call` bo'yicha.
  static bool meetingOf(CallInfo info, String me) => meetingIn(info.participants, me, callerUserId: info.callerUserId);

  /// Chaqiruvchi: `caller_user_id`, bo'lmasa tashkilotchi qatori.
  static String callerOf(CallInfo info) {
    if (info.callerUserId.isNotEmpty) return info.callerUserId;
    for (final p in info.participants) {
      if (p.isHost && p.userId.isNotEmpty) return p.userId;
    }
    return '';
  }

  /// Bilvosita belgi: `/ws/users/me` dagi hodisa xonada boshqa odam qo'ng'iroq
  /// boshlaganini aytadi, lekin jiringlash hodisasi (`call.incoming`) emas —
  /// meni `participant_user_ids` bilan taklif qilmagan qo'ng'iroq (web
  /// chatining sarlavhasidagi tugmalar, eski ilova) faqat shunday ko'rinadi:
  /// - `secure_chat.message_created` — backend xonaga yozgan qo'ng'iroq qatori
  ///   (havola yoki `message_type` `call`/`meeting` va `meta.call_id`), o'zim
  ///   yozgani emas;
  /// - `call.created` — chaqiruvchisi men emas;
  /// - `call.participant_invited` — taklif qilingan men;
  /// - `notification.created` — `meeting_invite` (`data|meta`: `room_id`, `call_id`).
  ///
  /// Natija — tekshirish uchun xona va qo'ng'iroq ([fromCallInfo]), yoki null.
  static ({String roomId, String callId})? hintOf(Map<String, dynamic> e, String me) {
    if (me.isEmpty) return null;
    final event = str(e['event']);
    final data = dict(e['data']);
    String roomOf(Map<String, dynamic> m) =>
        str(pick(e, const ['room_id']) ?? pick(data, const ['room_id']) ?? m['room_id']).trim();
    switch (event) {
      case 'secure_chat.message_created':
        final message = dict(e['message'] is Map ? e['message'] : data['message']);
        if (message.isEmpty) return null;
        final sender = str(
          pick(message, const ['sender_user_id', 'sender_id']) ?? pick(dict(message['sender']), const ['id']),
        ).trim();
        if (sender == me) return null;
        final link = _callLink.firstMatch('${str(message['filtered_content'])} ${str(message['content'])}');
        if (link != null) return _hint(link.group(1), link.group(2));
        final type = str(message['message_type']).trim().toLowerCase();
        if (type != 'call' && type != 'meeting') return null;
        final meta = dict(message['meta']);
        return _hint(roomOf(message), str(pick(meta, const ['call_id']) ?? pick(dict(meta['call']), const ['id'])));
      case 'call.created':
        final call = dict(e['call']);
        final caller = str(pick(e, const ['caller_user_id']) ?? pick(call, const ['caller_user_id'])).trim();
        if (caller == me) return null;
        return _hint(roomOf(call), eventCallId(e));
      case 'call.participant_invited':
        final participant = dict(e['participant']);
        final subject = str(pick(e, const ['participant_user_id', 'user_id']) ?? pick(participant, const ['user_id']))
            .trim();
        if (subject != me) return null;
        return _hint(roomOf(dict(e['call'])), eventCallId(e));
      case 'notification.created':
        final n = e['notification'] is Map ? dict(e['notification']) : e;
        final nd = dict(pickDefined(n, const ['data', 'meta']));
        final kind = str(pick(nd, const ['event']) ?? pick(n, const ['kind', 'event_type', 'type'])).trim();
        if (kind != 'meeting_invite') return null;
        return _hint(str(nd['room_id']), str(pick(nd, const ['call_id']) ?? pick(dict(nd['call']), const ['id'])));
    }
    return null;
  }

  static ({String roomId, String callId})? _hint(String? roomId, String? callId) {
    String clean(String? v) {
      final s = (v ?? '').trim();
      try {
        return Uri.decodeComponent(s);
      } catch (_) {
        return s;
      }
    }

    final room = clean(roomId);
    final call = clean(callId);
    return room.isEmpty || call.isEmpty ? null : (roomId: room, callId: call);
  }

  /// Bilvosita belgidan ([hintOf]) keyin o'qilgan `GET call` bo'yicha
  /// jiringlash, yoki null: qo'ng'iroq jonli emas yoki tugagan, men
  /// chaqirganman, men allaqachon javob berganman (qo'shildim, rad etdim…),
  /// qo'ng'iroq boshqalarga qaratilgan (men ro'yxatda yo'qman, chaqiruvchi esa
  /// boshqa odamni taklif qilgan — xonaning boshqa a'zosi bilan qo'ng'iroq yoki
  /// uchrashuv, menga emas) yoki u [hintFreshFor] dan eski.
  static IncomingCall? fromCallInfo(
    CallInfo info,
    String me, {
    required String roomId,
    required String callId,
    required DateTime now,
  }) {
    if (me.isEmpty || callId.isEmpty) return null;
    if (info.id.isNotEmpty && info.id != callId) return null;
    if (!isLiveStatus(info.status) || info.endedAt != null) return null;
    final caller = callerOf(info);
    if (caller == me) return null;
    final mine = info.participant(me)?.status ?? '';
    if (mine.isNotEmpty && mine != 'invited') return null;
    if (mine.isEmpty && info.participants.any((p) => p.userId.isNotEmpty && p.userId != caller && p.isInvited)) {
      return null;
    }
    final at = info.startedAt;
    if (at != null && now.difference(at) > hintFreshFor) return null;
    var avatar = '';
    for (final p in info.participants) {
      if (p.avatarUrl.isNotEmpty && (p.userId == caller || p.isHost)) {
        avatar = p.avatarUrl;
        break;
      }
    }
    return IncomingCall(
      roomId: info.roomId.isNotEmpty ? info.roomId : roomId,
      callId: callId,
      callType: info.callType == 'audio' ? 'audio' : 'video',
      callerName: info.hostName,
      callerUserId: caller,
      isMeeting: meetingOf(info, me),
      title: info.title,
      callerAvatarUrl: avatar,
    );
  }

  /// Hodisadagi qo'ng'iroq ID (`call_id` yoki `call.id`).
  static String eventCallId(Map<String, dynamic> e) =>
      str(pick(e, const ['call_id']) ?? pick(dict(e['call']), const ['id'])).trim();

  /// Hodisadagi mening holatim ('' — hodisa aytmaydi): `call.participants`
  /// dagi qatorim; hodisa men haqimda bo'lsa (`participant_user_id` yoki
  /// `participant.user_id`) — `participant.status`, `call.participant_*`
  /// hodisasining tepadagi `status` i yoki hodisa nomi.
  static String _eventMine(Map<String, dynamic> e, String me) {
    final call = dict(e['call']);
    for (final p in mapList(call['participants'], CallParticipant.fromJson)) {
      if (p.userId.isNotEmpty && p.userId == me) return p.status;
    }
    if (me.isEmpty) return '';
    final participant = dict(e['participant']);
    final subject = str(pick(e, const ['participant_user_id']) ?? pick(participant, const ['user_id'])).trim();
    if (subject != me) return '';
    final own = str(participant['status']).trim().toLowerCase();
    if (own.isNotEmpty) return own;
    final event = str(e['event']);
    if (event.startsWith('call.participant_')) {
      final top = str(e['status']).trim().toLowerCase();
      if (top.isNotEmpty) return top;
    }
    return _selfStatus[event] ?? '';
  }

  /// Qo'ng'iroq holati. `call.participant_*` hodisasida tepadagi `status` —
  /// qatnashchiniki (masalan, uchrashuvda boshqasi `missed`) — u yerda faqat
  /// `call.status` (aks holda MENING jiringlashim javobsiz bo'lib yopilardi).
  static String _eventStatus(Map<String, dynamic> e) {
    if (str(e['event']).startsWith('call.participant_')) return str(dict(e['call'])['status']);
    return str(pick(e, const ['status']) ?? dict(e['call'])['status']);
  }

  /// Hodisa jiringlashni hal qildimi.
  static bool eventDone(Map<String, dynamic> e, String me, {bool resume = false}) {
    if (str(e['event']) == 'call.ended') return true;
    return done(_eventStatus(e), _eventMine(e, me), resume: resume);
  }

  /// [eventDone] hodisasining sababi (`call.ended` — mening qatorim
  /// bo'lmasa javobsiz).
  static RingEndReason eventEndReason(Map<String, dynamic> e, String me) {
    final mine = _eventMine(e, me);
    if (str(e['event']) == 'call.ended') return endReason('ended', mine);
    return endReason(_eventStatus(e), mine);
  }

  /// `call.incoming` / `call.invited` dan jiringlash, yoki null:
  /// xona/ID yo'q, o'zim chaqirgan, qo'ng'iroq jonli emas ([liveStatuses]),
  /// men allaqachon ichida/rad etganman. Turi — [meetingIn] (ikki kishilik
  /// taklif — oddiy qo'ng'iroq).
  static IncomingCall? fromRingEvent(Map<String, dynamic> e, String me) {
    if (!ringEvents.contains(str(e['event']))) return null;
    final call = dict(e['call']);
    final ring = IncomingCall.fromJson(e);
    if (!ring.isValid) return null;
    final caller = str(e['caller_user_id']).trim();
    if (me.isNotEmpty && caller == me) return null;
    if (!isLiveStatus(strOrNull(call['status']))) return null;
    final parts = mapList(call['participants'], CallParticipant.fromJson);
    if (parts.any((p) => p.userId == me && _notRingable.contains(p.status))) return null;
    return ring.copyWith(isMeeting: meetingIn(parts, me, callerUserId: ring.callerUserId));
  }

  /// `support.call_created` (to'g'ridan-to'g'ri yoki `notification.created`
  /// ichida — `notification.data|meta.event`) dan jiringlash, yoki null.
  ///
  /// Qo'ng'iroq `message.call` yoki `call` ichida `{id, room_id, call_type,
  /// title, status}`; `message.call_id` / `room_id` ham bo'lishi mumkin (web
  /// `callOf`). O'zim (operator) boshlagan yoki faol bo'lmagan qo'ng'iroq
  /// jiringlamaydi.
  static IncomingCall? fromSupportEvent(Map<String, dynamic> e, String me) {
    var name = str(e['event']);
    var src = e;
    if (name == 'notification.created') {
      final n = e['notification'] is Map ? dict(e['notification']) : e;
      final nd = dict(pickDefined(n, const ['data', 'meta']));
      name = str(pickDefined(nd, const ['event']) ?? n['kind']);
      src = nd;
    }
    if (name != supportCallEvent) return null;
    final message = dict(src['message']);
    final call = dict(message['call'] ?? src['call']);
    final callId = str(pick(message, const ['call_id']) ?? pick(src, const ['call_id']) ?? pick(call, const ['id']))
        .trim();
    final roomId = str(
      pick(message, const ['room_id']) ?? pick(src, const ['room_id']) ?? pick(call, const ['room_id']),
    ).trim();
    if (callId.isEmpty || roomId.isEmpty) return null;
    final status = (strOrNull(call['status']) ?? 'active').toLowerCase();
    if (callOver.contains(status)) return null;
    // Operator (yuboruvchi) — o'zim bo'lsam, jiringlamaydi.
    final sender = str(
      pick(src, const ['operator_user_id', 'sender_user_id', 'caller_user_id']) ??
          pick(message, const ['sender_user_id', 'operator_user_id']),
    ).trim();
    if (me.isNotEmpty && sender == me) return null;
    return IncomingCall(
      roomId: roomId,
      callId: callId,
      callType: str(call['call_type']).trim().toLowerCase() == 'video' ? 'video' : 'audio',
      callerName: str(pick(src, const ['operator_name', 'sender_name']) ?? pick(message, const ['sender_name'])).trim(),
      callerUserId: sender,
      isSupport: true,
      title: str(call['title']).trim(),
    );
  }
}
