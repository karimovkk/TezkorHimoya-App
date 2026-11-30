import 'package:tezkor_himoya_app/core/network/api_client.dart';

/// Qo'ng'iroq HTTP so'rovlari (faqat [ApiClient] orqali).
///
/// Web manbasi: `lib/services/backend.ts` (listInvitedCalls, getCall,
/// getCallJoinToken, updateCallParticipant, leaveCall, endMeeting, endCall,
/// inviteCallParticipant, pauseCall, resumeCall, freeExtendCall,
/// createSecureChat, startCall). Yozib olish
/// so'rovlari (`recording-request`, `recording-permission`, `recording/start`)
/// — faqat `RecordingApi` da (`data/recording_api.dart`).
class CallsApi {
  const CallsApi(this._api);

  final ApiClient _api;

  static String _e(String s) => Uri.encodeComponent(s);

  static String _call(String roomId, String callId) => '/secure-chats/${_e(roomId)}/calls/${_e(callId)}';

  /// Menga kelgan kutilayotgan takliflar.
  Future<dynamic> invited() => _api.get('/calls/invited');

  /// Qo'ng'iroq holati va ishtirokchilari. Fondagi o'qish (ulanishdagi siyosat,
  /// davriy yangilash, uzilish tekshiruvi, jiringlash): 403 sessiyaga hodisa
  /// yubormaydi ([ApiClient.withSilentForbidden]) — xona a'zosi bo'lmagan
  /// taklif qilingan qatnashchiga backend shu yerda 403 beradi; `/auth/me`
  /// qayta o'qilib router yangilanmasin (ochiq qo'ng'iroq ekrani yopilardi).
  /// Xato baribir tashlanadi; join-token (foydalanuvchi amali) odatdagidek.
  Future<dynamic> call(String roomId, String callId) =>
      ApiClient.withSilentForbidden(() => _api.get(_call(roomId, callId)));

  /// LiveKit ma'lumoti (qatnashchi sifatida qo'shilish).
  Future<dynamic> joinToken(String roomId, String callId) => _api.get('${_call(roomId, callId)}/join-token');

  /// O'z ishtirokchi holatim: `{status: declined}`, `{mic_enabled}`, `{camera_enabled}`.
  Future<dynamic> updateParticipant(String roomId, String callId, String userId, Map<String, dynamic> patch) =>
      _api.patch('${_call(roomId, callId)}/participants/${_e(userId)}', body: patch);

  /// Qatnashchi (yoki uchrashuvni tugatmasdan tashkilotchi) chiqadi.
  /// [receiveTimeout] — javobni kutish chegarasi (so'rov baribir yuboriladi).
  Future<dynamic> leave(String roomId, String callId, {Duration? receiveTimeout}) =>
      _api.post('${_call(roomId, callId)}/leave', body: const <String, dynamic>{}, receiveTimeout: receiveTimeout);

  /// Chaqiruvchi (tashkilotchi) uchrashuvni hamma uchun tugatadi.
  Future<dynamic> endMeeting(String roomId, String callId, {Duration? receiveTimeout}) =>
      _api.post('${_call(roomId, callId)}/end', body: const <String, dynamic>{}, receiveTimeout: receiveTimeout);

  /// Zaxira: qo'ng'iroqni tugatish (xona yo'lisiz).
  Future<dynamic> endCall(String callId, {Duration? receiveTimeout}) =>
      _api.send('PATCH', '/calls/${_e(callId)}', body: const {'status': 'ended'}, receiveTimeout: receiveTimeout);

  // ── Tashkilotchi: ishtirokchilar (web `inviteCallParticipant`) ──

  /// Tashkilotchi odamni uchrashuvga taklif qiladi: `{user_id, role}`.
  /// Ovozsiz qilish va chiqarish — [updateParticipant] (`{mic_enabled}`,
  /// `{status: 'removed'}`).
  Future<dynamic> addParticipant(String roomId, String callId, String userId, {String role = 'participant'}) =>
      _api.post('${_call(roomId, callId)}/participants', body: {'user_id': userId, 'role': role});

  // ── Vaqt: pauza va uzaytirish (web `pauseCall`, `resumeCall`, `freeExtendCall`) ──

  /// Uchrashuvni to'xtatish (`{minutes, reason}`) — javob CallSessionOut.
  Future<dynamic> pause(String roomId, String callId, {int minutes = 5, String reason = ''}) =>
      _api.post('${_call(roomId, callId)}/pause', body: {'minutes': minutes, 'reason': reason});

  /// Pauzadan davom ettirish — javob CallSessionOut (yangi `auto_end_at`).
  Future<dynamic> resume(String roomId, String callId) =>
      _api.post('${_call(roomId, callId)}/resume', body: const <String, dynamic>{});

  /// Qisqa uzaytirish (bir marta; ikkinchisi 409) — javob CallSessionOut.
  Future<dynamic> freeExtend(String roomId, String callId, {int minutes = 3}) =>
      _api.post('${_call(roomId, callId)}/free-extend', body: {'minutes': minutes});

  // ── Yaratish (web `createSecureChat`, `startCall`) ──

  /// Uchrashuv uchun xona: `{client_user_id, seller_user_id?}` (faqat
  /// `meetings.manage` yoki xodim; mijoz xona yaratmaydi).
  Future<dynamic> createRoom({required String clientUserId, String sellerUserId = ''}) => _api.post(
    '/secure-chats',
    body: {'client_user_id': clientUserId, if (sellerUserId.isNotEmpty) 'seller_user_id': sellerUserId},
  );

  /// Xonada qo'ng'iroq boshlash: `{call_type, title, participant_user_ids?,
  /// max_duration_minutes?}` — javob CallSessionOut va `livekit_*`.
  Future<dynamic> createCall(
    String roomId, {
    required String callType,
    required String title,
    List<String> participantUserIds = const [],
    int maxDurationMinutes = 0,
  }) => _api.post(
    '/secure-chats/${_e(roomId)}/calls',
    body: {
      'call_type': callType,
      'title': title,
      if (participantUserIds.isNotEmpty) 'participant_user_ids': participantUserIds,
      if (maxDurationMinutes > 0) 'max_duration_minutes': maxDurationMinutes,
    },
  );
}
