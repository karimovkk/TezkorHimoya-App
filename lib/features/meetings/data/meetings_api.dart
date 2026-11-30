import 'package:tezkor_himoya_app/core/network/api_client.dart';

/// Uchrashuvlar HTTP so'rovlari (faqat [ApiClient] orqali).
///
/// Web: `lib/services/backend.ts` — `listInvitedCalls`, `getCallJoinToken`,
/// `createSecureChat`, `startCall` (`MeetingLauncher.tsx` `start`).
class MeetingsApi {
  const MeetingsApi(this._api);

  final ApiClient _api;

  static String _e(String s) => Uri.encodeComponent(s);

  /// Men tashkil qilgan yoki taklif qilingan uchrashuv va qo'ng'iroqlar.
  Future<dynamic> invited() => _api.get('/calls/invited');

  /// O'z LiveKit kirishim — xona a'zosi bo'lmagan taklif qilingan odamga ham.
  Future<dynamic> joinToken(String roomId, String callId) =>
      _api.get('/secure-chats/${_e(roomId)}/calls/${_e(callId)}/join-token');

  /// Uchrashuv xonasi: sotuvchi — xonaning sotuvchi tomoni, birinchi taklif
  /// qilingan — mijoz tomoni (web: "A seller hosts as the room's seller side").
  Future<dynamic> createRoom({required String clientUserId, required String sellerUserId}) =>
      _api.post('/secure-chats', body: {'client_user_id': clientUserId, 'seller_user_id': sellerUserId});

  /// Xonada video uchrashuv: `{call_type: video, title, participant_user_ids,
  /// max_duration_minutes}` — javob CallSessionOut (`livekit_*` bilan).
  Future<dynamic> createCall(
    String roomId, {
    required String title,
    required List<String> participantUserIds,
    int maxDurationMinutes = 60,
  }) => _api.post(
    '/secure-chats/${_e(roomId)}/calls',
    body: {
      'call_type': 'video',
      'title': title,
      'participant_user_ids': participantUserIds,
      'max_duration_minutes': maxDurationMinutes,
    },
  );
}
