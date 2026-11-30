import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/calls/call_session.dart';
import 'package:tezkor_himoya_app/core/network/json_read.dart';
import 'package:tezkor_himoya_app/core/providers.dart';

import 'package:tezkor_himoya_app/features/meetings/data/meetings_api.dart';
import 'package:tezkor_himoya_app/features/meetings/data/models/meeting_item.dart';

final meetingsRepositoryProvider = Provider<MeetingsRepository>(
  (ref) => MeetingsRepository(MeetingsApi(ref.read(apiClientProvider))),
);

/// Uchrashuvlar: JSON → modellar va qo'ng'iroq sessiyasi ([CallSession]).
class MeetingsRepository {
  MeetingsRepository(this._api);

  final MeetingsApi _api;

  /// Uchrashuv davomiyligi chegarasi (web `maxDurationMinutes: 60`).
  static const maxDurationMinutes = 60;

  Future<List<MeetingItem>> list() async => MeetingItem.parseList(await _api.invited());

  /// Uchrashuvga qo'shilish (xona a'zosi bo'lmasa ham): join-token →
  /// [CallSession]. Web tartibi: `livekit_*` avval, keyin qisqa nom.
  ///
  /// Uchrashuvda telefon kabi "javob bermadi / rad etdi → tugatish" yo'q
  /// ([CallSession.autoEnd] false — web uchrashuvi ham shunday): tashkilotchi
  /// boshqalarni kutadi yoki taklif qiladi.
  Future<CallSession> join({
    required String roomId,
    required String callId,
    required String callType,
    String title = '',
    bool isCaller = false,
  }) async {
    final creds = dict(await _api.joinToken(roomId, callId));
    return sessionOf(creds, roomId: roomId, callId: callId, callType: callType, title: title, isCaller: isCaller);
  }

  /// Yangi video uchrashuv (web `MeetingLauncher.start`): avval xona —
  /// men sotuvchi tomoni, birinchi tanlangan — mijoz tomoni; keyin xonada
  /// qo'ng'iroq, hamma tanlanganlar taklif qilinadi. Javobda LiveKit tokeni
  /// bo'lmasa — join-token. Natija — tashkilotchi sessiyasi.
  Future<CallSession> create({required String me, required List<String> participantIds, required String title}) async {
    final room = dict(await _api.createRoom(clientUserId: participantIds.first, sellerUserId: me));
    final roomId = str(pick(room, const ['id', 'room_id']) ?? pick(dict(room['room']), const ['id'])).trim();
    if (roomId.isEmpty) throw const FormatException('secure chat room id missing');
    final call = dict(
      await _api.createCall(
        roomId,
        title: title,
        participantUserIds: participantIds,
        maxDurationMinutes: maxDurationMinutes,
      ),
    );
    final callId = str(pick(call, const ['id', 'call_id', 'call_session_id'])).trim();
    final s = sessionOf(call, roomId: roomId, callId: callId, callType: 'video', title: title, isCaller: true);
    if (s.canJoin || callId.isEmpty) return s;
    return join(roomId: roomId, callId: callId, callType: 'video', title: title, isCaller: true);
  }

  /// join-token yoki CallSessionOut javobi → [CallSession] (uchrashuv uchun).
  static CallSession sessionOf(
    Map<String, dynamic> creds, {
    required String roomId,
    required String callId,
    required String callType,
    String title = '',
    bool isCaller = false,
  }) => CallSession.fromJson(
    {
      ...creds,
      'url': pick(creds, const ['livekit_url', 'url']),
      'token': pick(creds, const ['livekit_token', 'token']),
      'room': pick(creds, const ['livekit_room', 'room']),
      'id': callId,
      'room_id': roomId,
      'call_type': callType,
    },
    title: title,
    isCaller: isCaller,
  ).copyWith(autoEnd: false);
}
