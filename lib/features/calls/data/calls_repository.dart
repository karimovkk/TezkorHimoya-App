import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/calls/call_session.dart';
import 'package:tezkor_himoya_app/core/network/api_client.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/network/json_read.dart';
import 'package:tezkor_himoya_app/core/providers.dart';
import 'package:tezkor_himoya_app/features/calls/data/call_livekit_url.dart';
import 'package:tezkor_himoya_app/features/calls/data/call_signal_socket.dart';
import 'package:tezkor_himoya_app/features/calls/data/calls_api.dart';
import 'package:tezkor_himoya_app/features/calls/data/models/call_info.dart';
import 'package:tezkor_himoya_app/features/calls/data/models/call_limits.dart';
import 'package:tezkor_himoya_app/features/calls/data/models/call_patch_result.dart';
import 'package:tezkor_himoya_app/features/calls/data/models/invited_call.dart';

final callsRepositoryProvider = Provider<CallsRepository>((ref) => CallsRepository(ref.read(apiClientProvider)));

final callActionsRepositoryProvider = Provider<CallActionsRepository>(
  (ref) => CallActionsRepository(ref.read(apiClientProvider)),
);

/// [CallActionsRepository.inviteAll] natijasi: `sent` — taklif qilinganlar,
/// `failed` — qayta urinsa bo'ladiganlar, `refused` — 403 (taklif bu
/// hisobniki emas; qolganlari yuborilmadi va ular ham `failed` da).
typedef CallInviteResult = ({List<String> sent, List<String> failed, bool refused});

/// Yangi qo'ng'iroq ([CallActionsRepository.createCall]): holat va ulanish
/// ma'lumoti (`session.canJoin` false bo'lsa — ekran yangi join-token bilan
/// qayta urinadi).
typedef CallStart = ({CallInfo info, CallSession session});

/// Qo'ng'iroqlar: JSON → modellar, qo'shilish, rad etish, tugatish.
class CallsRepository {
  CallsRepository(this._client) : _api = CallsApi(_client);

  final ApiClient _client;
  final CallsApi _api;

  Future<List<InvitedCall>> invited() async =>
      mapList(listFrom(await _api.invited(), const ['items', 'data', 'calls']), InvitedCall.fromJson);

  Future<CallInfo> call(String roomId, String callId) async => CallInfo.fromJson(dict(await _api.call(roomId, callId)));

  /// Qatnashchi sifatida qo'shilish: join-token → [CallSession].
  Future<CallSession> join({
    required String roomId,
    required String callId,
    required String callType,
    String title = '',
    bool isCaller = false,
  }) async {
    final creds = dict(await _api.joinToken(roomId, callId));
    return joinSession(creds, roomId: roomId, callId: callId, callType: callType, title: title, isCaller: isCaller);
  }

  /// join-token javobi (`livekit_url|url`, `livekit_token|token`,
  /// `livekit_room|room`, `quality_policy`) → [CallSession].
  static CallSession joinSession(
    Map<String, dynamic> creds, {
    required String roomId,
    required String callId,
    required String callType,
    String title = '',
    bool isCaller = false,
  }) => CallSession.fromJson(
    {
      ...creds,
      // Web tartibi: `livekit_*` avval, keyin qisqa nom.
      'url': callLivekitUrl(pick(creds, const ['livekit_url', 'url'])),
      'token': pick(creds, const ['livekit_token', 'token']),
      'room': pick(creds, const ['livekit_room', 'room']),
      'id': callId,
      'room_id': roomId,
      'call_type': callType,
    },
    title: title,
    isCaller: isCaller,
  );

  /// Kiruvchi qo'ng'iroqni rad etish (eng yaxshi urinish, xato e'tiborsiz).
  Future<void> decline(String roomId, String callId, String userId) async {
    try {
      await _api.updateParticipant(roomId, callId, userId, const {'status': 'declined'});
    } on ApiError {
      // Karta allaqachon yopilgan; xona o'z socketidan ham eshitadi.
    }
  }

  /// O'z mikrofon/kamera holatini ro'yxatga yozish.
  Future<CallPatchResult> updateSelf(String roomId, String callId, String userId, Map<String, dynamic> patch) async =>
      CallPatchResult.fromJson(await _api.updateParticipant(roomId, callId, userId, patch));

  /// Tugatish va chiqish so'rovlarida javobni shuncha kutamiz: ekran yopilishi,
  /// hisobdan chiqish yoki ilovaning yopilishi ushlanib qolmasin (so'rov
  /// baribir yuboriladi).
  static const farewellTimeout = Duration(seconds: 3);

  /// Tugatish: chaqiruvchi — uchrashuvni hamma uchun (`/end`, bo'lmasa
  /// `PATCH /calls/{id}`), qatnashchi — `/leave`. Xatolar e'tiborsiz.
  Future<void> hangUp(CallSession s) async {
    final room = s.roomId ?? '';
    final callId = s.sessionId;
    if (callId.isEmpty) return;
    try {
      if (s.isCaller) {
        if (room.isNotEmpty) {
          try {
            await _api.endMeeting(room, callId, receiveTimeout: farewellTimeout);
            return;
          } on ApiError {
            // Zaxira yo'lga o'tamiz.
          }
        }
        await _api.endCall(callId, receiveTimeout: farewellTimeout);
      } else if (room.isNotEmpty) {
        await _api.leave(room, callId, receiveTimeout: farewellTimeout);
      }
    } on ApiError {
      // Qo'ng'iroq baribir yopiladi.
    }
  }

  /// Faqat chiqish (`POST .../leave`), chaqiruvchi bo'lsa ham: kutilmaganda
  /// yopilgan uchrashuv qolganlar uchun davom etadi. Xatolar e'tiborsiz.
  Future<void> leave(CallSession s) async {
    final room = s.roomId ?? '';
    if (room.isEmpty || s.sessionId.isEmpty) return;
    try {
      await _api.leave(room, s.sessionId, receiveTimeout: farewellTimeout);
    } on ApiError {
      // Backend LiveKit'dan ham biladi.
    }
  }

  /// Signal socketi (`/ws/secure-chats/{room}/calls/{call}`).
  CallSignalSocket signalSocket(String roomId, String callId) =>
      CallSignalSocket(_client, roomId: roomId, callId: callId);
}

/// Qo'ng'iroq ichidagi va uni boshlovchi amallar: taklif, ovozsiz qilish,
/// chiqarish, pauza, uzaytirish, yozib olish kelishuvi, xona va qo'ng'iroq
/// yaratish (JSON → model).
///
/// [CallsRepository] dan alohida klass: testlardagi soxtalar `implements
/// CallsRepository` qiladi — yangi a'zolar ularni buzmasin; bu amallar uchun
/// esa o'z soxtasi yoziladi ([callActionsRepositoryProvider] almashtiriladi).
///
/// Qo'ng'iroq ichidagi amallarda 403 sessiyaga hodisa yubormaydi
/// ([ApiClient.withSilentForbidden]): bu "shu amal sizniki emas" degani —
/// tugma ekrandan olinadi (web `dropPerm`), hisob ruxsatlari o'zgargani emas;
/// qo'ng'iroq paytida `/auth/me` qayta o'qilib router yangilanmasin. Xato
/// baribir tashlanadi. Xona va qo'ng'iroq yaratish — odatdagidek.
///
/// Web: `lib/services/backend.ts` (inviteCallParticipant, updateCallParticipant,
/// pauseCall, resumeCall, freeExtendCall, createSecureChat, startCall),
/// qoidalar — `CallRoom.tsx`, `MeetingLauncher.tsx`.
/// Yozib olish kelishuvi — yagona yo'l `RecordingApi` (`recording_api.dart`;
/// 403 jim, xato yutiladi), bu yerda takrorlanmaydi.
class CallActionsRepository {
  CallActionsRepository(ApiClient client) : _api = CallsApi(client);

  final CallsApi _api;

  static Future<T> _inCall<T>(Future<T> Function() body) => ApiClient.withSilentForbidden(body);

  /// CallSessionOut: tekis (web `normCall`), zaxira — `call` ichida.
  static Map<String, dynamic> _callJson(Object? body) {
    final d = dict(body);
    final call = d['call'];
    return str(d['id']).trim().isEmpty && call is Map ? {...d, ...dict(call)} : d;
  }

  static CallInfo _info(Object? body) => CallInfo.fromJson(_callJson(body));

  // ── Ishtirokchilar (tashkilotchi: `permissions`) ──

  /// Bitta odamni taklif qilish (`POST .../participants {user_id, role: participant}`).
  Future<void> invite(String roomId, String callId, String userId) async {
    await _inCall(() => _api.addParticipant(roomId, callId, userId));
  }

  /// Bir nechta odamni navbat bilan taklif qiladi (web `sendInvites`):
  /// boshqa xato — o'sha odam [CallInviteResult] `failed` ga ("N ta taklif
  /// yuborilmadi · Qayta urinish"); 403 — `refused`, qolganlari yuborilmaydi
  /// (taklif tugmasi yo'qoladi). Takror va bo'sh ID lar tashlanadi.
  Future<CallInviteResult> inviteAll(String roomId, String callId, Iterable<String> userIds) async {
    final ids = <String>[];
    for (final raw in userIds) {
      final id = raw.trim();
      if (id.isNotEmpty && !ids.contains(id)) ids.add(id);
    }
    final sent = <String>[];
    final failed = <String>[];
    for (var i = 0; i < ids.length; i++) {
      try {
        await invite(roomId, callId, ids[i]);
        sent.add(ids[i]);
      } on ApiError catch (e) {
        if (e.isForbidden) return (sent: sent, failed: [...failed, ...ids.sublist(i)], refused: true);
        failed.add(ids[i]);
      }
    }
    return (sent: sent, failed: failed, refused: false);
  }

  /// Boshqa qatnashchining mikrofoni: `PATCH .../participants/{user} {mic_enabled}`
  /// (`enabled: false` — ovozsiz qilish).
  Future<void> setParticipantMic(String roomId, String callId, String userId, {required bool enabled}) async {
    await _inCall(() => _api.updateParticipant(roomId, callId, userId, {'mic_enabled': enabled}));
  }

  /// Uchrashuvdan chiqarish: `PATCH .../participants/{user} {status: removed}`.
  Future<void> removeParticipant(String roomId, String callId, String userId) async {
    await _inCall(() => _api.updateParticipant(roomId, callId, userId, const {'status': 'removed'}));
  }

  // ── Vaqt: pauza va uzaytirish (tashkilotchi, `can_end`) ──

  /// Pauza (`{minutes: 5, reason: ''}`); qolgan vaqt javobdan olinadi.
  /// 404/405 — backendda yo'q, 403 — ruxsat yo'q: ikkalasida tugma yo'qoladi.
  Future<CallInfo> pause(
    String roomId,
    String callId, {
    int minutes = CallLimits.pauseMinutes,
    String reason = '',
  }) async => _info(await _inCall(() => _api.pause(roomId, callId, minutes: minutes, reason: reason)));

  /// Pauzadan davom ettirish; javobda yangi `auto_end_at`.
  Future<CallInfo> resume(String roomId, String callId) async =>
      _info(await _inCall(() => _api.resume(roomId, callId)));

  /// Qisqa uzaytirish ([CallLimits.freeExtensionMinutes], bir marta). 409 —
  /// ishlatilgan ([CallLimits.withFreeExtensionUsed]); tarmoq xatosi tugmani olmaydi.
  Future<CallInfo> freeExtend(String roomId, String callId, {int minutes = CallLimits.defaultFreeMinutes}) async =>
      _info(await _inCall(() => _api.freeExtend(roomId, callId, minutes: minutes)));

  /// Uchrashuvni hamma uchun tugatish (`POST …/end`) — chaqiruvchi bo'lmagan
  /// tashkilotchi (`permissions.can_end`) uchun; chaqiruvchi esa oddiy
  /// "Tugatish" bilan tugatadi ([CallsRepository.hangUp]). Xato tashlanadi.
  Future<void> endMeeting(String roomId, String callId) async {
    await _inCall(() => _api.endMeeting(roomId, callId));
  }

  // ── Yaratish (403 — uchrashuv bu hisobga yopiq, 402/405/501 — yoqilmagan) ──

  /// Uchrashuv xonasi (`POST /secure-chats`): yangi xona ID si ('' — javobda yo'q).
  /// Advokat/yurist tashkilotchi bo'lsa: `clientUserId` — birinchi taklif
  /// qilingan, `sellerUserId` — o'zi (web `MeetingLauncher`).
  Future<String> createRoom({required String clientUserId, String sellerUserId = ''}) async {
    final d = dict(await _api.createRoom(clientUserId: clientUserId.trim(), sellerUserId: sellerUserId.trim()));
    return str(pick(d, const ['id', 'room_id']) ?? pick(dict(d['room']), const ['id'])).trim();
  }

  /// Xonada qo'ng'iroq boshlaydi (chaqiruvchi — men). Javobda `livekit_*`
  /// bo'lmasa bir marta join-token so'raladi; u ham olinmasa
  /// `session.canJoin == false` qaytadi (ekran o'zi qayta urinadi). Javobda
  /// qo'ng'iroq ID si bo'lmasa (`info.id` bo'sh) — qo'ng'iroq ochilmaydi.
  Future<CallStart> createCall(
    String roomId, {
    required String callType,
    String title = '',
    List<String> participantUserIds = const [],
    int maxDurationMinutes = 0,
  }) async {
    final body = _callJson(
      await _api.createCall(
        roomId,
        callType: callType,
        title: title.trim(),
        participantUserIds: [
          for (final id in participantUserIds)
            if (id.trim().isNotEmpty) id.trim(),
        ],
        maxDurationMinutes: maxDurationMinutes,
      ),
    );
    final info = CallInfo.fromJson(body);
    final room = info.roomId.isNotEmpty ? info.roomId : roomId;
    final type = info.callType == 'audio' || info.callType == 'video' ? info.callType : callType;
    final name = title.trim().isNotEmpty ? title.trim() : info.title;
    CallSession session(Map<String, dynamic> creds) =>
        CallsRepository.joinSession(creds, roomId: room, callId: info.id, callType: type, title: name, isCaller: true);
    var s = session(body);
    if (!s.canJoin && info.id.isNotEmpty && room.isNotEmpty) {
      try {
        s = session(dict(await _api.joinToken(room, info.id)));
      } on ApiError {
        // Ulanib bo'lmasa ekran o'zi yangi join-token bilan qayta urinadi.
      }
    }
    return (info: info, session: s);
  }
}
