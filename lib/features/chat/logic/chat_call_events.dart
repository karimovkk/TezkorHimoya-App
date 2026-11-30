import 'package:tezkor_himoya_app/core/network/json_read.dart';
import 'package:tezkor_himoya_app/core/transcripts/call_recording_tag.dart';

import '../data/models/chat_call.dart';

/// Xona socketida keladigan `call.*` hodisalari (web `lib/callEvents.ts`).
/// Boshqa `call.*` nomlar ham qo'ng'iroq hodisasi ([isChatCallEvent]) — xabar
/// sifatida o'qilmaydi. Backend 2026-11-21 dan (MOBILE §7.2) pauza, uzaytirish
/// va yozib olish hodisalari qo'ng'iroq socketida va `/ws/users/me` da ham
/// keladi; xona socketida ham kelaveradi.
const chatCallEvents = {
  'call.created',
  'call.participant_invited',
  'call.participant_joined',
  'call.participant_left',
  'call.participant_removed',
  'call.participant_updated',
  'call.updated',
  'call.ended',
  'call.recording_requested',
  'call.recording_permission_updated',
  'call.recording_started',
  'call.recording_consent_updated',
  'call.recording_stopped',
  'call.extended',
  'call.paused',
  'call.resumed',
  'call.upgraded_to_video',
};

/// Xona kadri qo'ng'iroq hodisasimi: ro'yxatdagi yoki boshqa har qanday `call.*` nom.
bool isChatCallEvent(String event) => chatCallEvents.contains(event) || event.startsWith('call.');

/// Hodisa nomidan qatnashchi holati (web `IncomingCallWatcher` `SELF_STATUS`).
const _statusOfEvent = {
  'call.participant_joined': 'joined',
  'call.participant_left': 'left',
  'call.participant_removed': 'removed',
};

/// Qatnashchi holatlari (qo'ng'iroq holatidan farqli: `active`, `ringing`,
/// `ended` qo'ng'iroqniki).
const _memberStatuses = {'invited', 'host', 'joined', 'left', 'declined', 'removed', 'kicked', 'missed', 'busy'};

/// Hodisadagi qo'ng'iroq ID (`call_id` yoki `call.id`).
String chatCallEventId(Map<String, dynamic> frame) =>
    str(pick(frame, const ['call_id']) ?? pick(dict(frame['call']), const ['id'])).trim();

/// Hodisadagi qo'ng'iroq holati (`status` yoki `call.status`), kichik harfda.
String chatCallEventStatus(Map<String, dynamic> frame) =>
    str(pick(frame, const ['status']) ?? pick(dict(frame['call']), const ['status'])).trim().toLowerCase();

/// Hodisa qaysi qatnashchi haqida (`participant_user_id` yoki `participant.user_id`).
String _subjectOf(Map<String, dynamic> frame) {
  final p = dict(frame['participant']);
  return str(pick(frame, const ['participant_user_id']) ?? pick(p, const ['user_id', 'id'])).trim();
}

/// Hodisa bo'yicha mening holatim ('' — hodisa men haqimda emas yoki
/// noma'lum): avval `call.participants` dagi qatorim, keyin hodisa men
/// haqimda bo'lsa — `participant.status`, qatnashchi holati bo'lgan `status`
/// yoki hodisa nomi (qo'shildi / chiqdi / chiqarildi). Web: `eventDone`.
String chatCallSelfStatus(String event, Map<String, dynamic> frame, String me) {
  if (me.isEmpty) return '';
  for (final m in mapList(dict(frame['call'])['participants'], ChatCall.memberOf)) {
    if (m.userId == me) return m.status;
  }
  if (_subjectOf(frame) != me) return '';
  final own = str(dict(frame['participant'])['status']).trim().toLowerCase();
  if (own.isNotEmpty) return own;
  final top = str(frame['status']).trim().toLowerCase();
  if (_memberStatuses.contains(top)) return top;
  return _statusOfEvent[event] ?? '';
}

/// Tepadagi `status` qo'ng'iroqniki bo'lmasligi mumkin bo'lgan hodisalar:
/// qatnashchi (`missed` — bitta qatnashchi), yozib olish (yozuv holati) va
/// uzaytirish so'rovi (so'rov holati) — ularda faqat `call.status` qaraladi.
bool _ownStatusEvent(String event) =>
    event.startsWith('call.participant_') || event.startsWith('call.recording_') || event.contains('_extension_');

/// Qo'ng'iroq tugadimi: `call.ended` yoki yakuniy holat. `call.participant_*`,
/// `call.recording_*` va uzaytirish so'rovi hodisalarida tepadagi `status`
/// qatnashchiniki, yozuvniki yoki so'rovniki bo'lishi mumkin — u yerda faqat
/// `call.status` qaraladi.
bool chatCallEventOver(String event, Map<String, dynamic> frame) {
  if (event == 'call.ended') return true;
  final status = _ownStatusEvent(event)
      ? str(dict(frame['call'])['status']).trim().toLowerCase()
      : chatCallEventStatus(frame);
  return ChatCall.terminalStatuses.contains(status);
}

/// Xonadagi bitta qo'ng'iroq haqida bilinganlar — socket hodisalari va
/// `GET .../calls` tarixidan yig'iladi; tasmadagi qo'ng'iroq kartasi
/// ("Javobsiz qo'ng'iroq", "Audio qo'ng'iroq · 12 daqiqa") shundan yasaladi.
class ChatCallTrack {
  ChatCallTrack(this.id);

  final String id;

  /// `audio` | `video` ('' — noma'lum: video deb ko'rsatiladi, web kabi).
  String callType = '';
  String callerId = '';
  DateTime? startedAt;
  DateTime? endedAt;

  /// Backend bergan davomiylik (bo'lsa — vaqtlar farqidan ustun).
  Duration? serverDuration;
  bool over = false;

  /// Qo'ng'iroq shu ekranda jonli ko'rindi (socket hodisasi yoki ro'yxatda
  /// faol): tugashigacha kuzatilgan — "javobsiz" xulosasi ishonchli.
  bool seenLive = false;

  /// Ishtirokchilar ro'yxati haqiqiy (chaqiruvchi ro'yxatda) ekani bilindi.
  bool rosterKnown = false;

  /// Men qo'shildim (shu qurilmada, boshqa qurilmada yoki ro'yxat bo'yicha).
  bool joinedByMe = false;

  /// Mendan boshqa birov qo'shildi (chiquvchi qo'ng'iroqqa javob berildi).
  bool answered = false;

  /// Shu qurilmada jiringladi va men javob bermadim (`missedCallsProvider` —
  /// jiringlash dvigateli yozgan): ishtirokchilar ro'yxatisiz ham "Javobsiz".
  bool missedHere = false;

  /// Yozuv turi va holati (`recording_mode`, `recording_status`): Tezkor
  /// Himoya'dagi yozuvni advokat matnga o'gira oladi.
  CallRecordingTag recording = CallRecordingTag.none;

  bool get video => callType != 'audio';
  bool outgoing(String me) => me.isNotEmpty && callerId == me;

  /// Menga kelgan, men qo'shilmasdan (rad etib yoki javob bermay) tugagan.
  bool missedFor(String me) {
    if (!over || joinedByMe || me.isEmpty) return false;
    if (missedHere) return callerId != me;
    return callerId.isNotEmpty && callerId != me && (rosterKnown || seenLive);
  }

  /// Shu qurilmadagi javobsiz qo'ng'iroq yozuvi ([missedHere]). Qo'ng'iroq
  /// haqida boshqa ma'lumot bo'lmasa (tarix o'qilmagan) — yozuvning o'zidan:
  /// men uchun jiringlash tugagan, qo'ng'iroq tugagan deb hisoblanadi.
  void markMissed({required String callerUserId, required String type, required DateTime at}) {
    missedHere = true;
    if (callerId.isEmpty && callerUserId.isNotEmpty) callerId = callerUserId;
    if (callType.isEmpty && type.isNotEmpty) callType = type;
    if (startedAt == null && !seenLive) {
      startedAt = at;
      over = true;
      endedAt ??= at;
    }
  }

  /// O'zim boshlagan, hech kim javob bermay tugagan.
  bool noAnswerFor(String me) => over && outgoing(me) && !answered && (rosterKnown || seenLive);

  /// Gaplashilgan vaqt (faqat kimdir javob bergan bo'lsa).
  Duration? talkFor(String me) {
    if (!(outgoing(me) ? answered : joinedByMe)) return null;
    final server = serverDuration;
    if (server != null) return server;
    final a = startedAt;
    final b = endedAt;
    if (a == null || b == null || !b.isAfter(a)) return null;
    return b.difference(a);
  }

  /// `GET .../calls` qatori (backend — ishonchli manba; mahalliy bilim
  /// o'chirilmaydi: tugagan qo'ng'iroq "faol" bo'lib qaytmaydi).
  void absorb(ChatCall c, String me) {
    final type = c.callType.trim().toLowerCase();
    if (type.isNotEmpty) callType = type;
    if (c.callerUserId.isNotEmpty) callerId = c.callerUserId;
    startedAt = c.startedAt ?? startedAt;
    if (c.isOver) {
      over = true;
      endedAt = c.endedAt ?? endedAt;
    } else if (c.isLive && !over) {
      seenLive = true;
    }
    if (c.rosterKnown) rosterKnown = true;
    if (c.answeredBy(me)) joinedByMe = true;
    if (c.answeredByOthers(me)) answered = true;
    if (c.durationSeconds > 0) serverDuration = Duration(seconds: c.durationSeconds);
    recording = CallRecordingTag.merge(recording, c.raw);
  }

  /// Xona socketidagi hodisa; [now] — hodisa kelgan vaqt (backend vaqti
  /// bo'lmasa shu olinadi).
  void apply(String event, Map<String, dynamic> frame, String me, DateTime now) {
    final call = dict(frame['call']);
    final type = str(call['call_type'] ?? frame['call_type']).trim().toLowerCase();
    if (type.isNotEmpty) callType = type;
    // Yozuv: `call` ichida, `call.recording_*` hodisalarida tepada ham.
    recording = CallRecordingTag.merge(recording, call);
    if (event.startsWith('call.recording_')) recording = CallRecordingTag.merge(recording, frame);
    final caller = str(pick(frame, const ['caller_user_id']) ?? pick(call, const ['caller_user_id'])).trim();
    if (caller.isNotEmpty) callerId = caller;
    startedAt ??= dateOf(call['started_at']) ?? now;
    final members = mapList(call['participants'], ChatCall.memberOf).where((m) => m.userId.isNotEmpty).toList();
    if (callerId.isNotEmpty && members.any((m) => m.userId == callerId)) rosterKnown = true;
    for (final m in members) {
      if (m.userId != me && ChatCall.answeredStatuses.contains(m.status)) answered = true;
    }
    if (ChatCall.answeredStatuses.contains(chatCallSelfStatus(event, frame, me))) joinedByMe = true;
    final who = _subjectOf(frame);
    if (event == 'call.participant_joined' && who.isNotEmpty && who != me) answered = true;
    if (chatCallEventOver(event, frame)) {
      over = true;
      endedAt ??= dateOf(call['ended_at']) ?? now;
    } else if (!over) {
      seenLive = true;
    }
  }
}
