import 'package:tezkor_himoya_app/core/network/json_read.dart';
import 'package:tezkor_himoya_app/features/calls/data/models/call_participant.dart';
import 'package:tezkor_himoya_app/features/calls/data/models/invited_call.dart';

/// Kiruvchi qo'ng'iroq (jiringlash).
///
/// Manbalar (bitta `fromJson` hammasini o'qiydi):
/// - `/ws/users/me` dagi `call.incoming` / `call.invited` (bir xil payload):
///   `{room_id, call_id, caller_user_id, caller_name?, call: {id, room_id,
///   status, call_type, caller_name?, participants[]}}`;
/// - `GET /calls/invited` elementi: `{room_id, call_id|id, call_type, title,
///   caller_name, status, call_status}`;
/// - operator boshlagan yordam qo'ng'irog'i (`support.call_created`,
///   [isSupport]) — `RingRules.fromSupportEvent`;
/// - [toPayload] natijasi (router `extra`).
class IncomingCall {
  const IncomingCall({
    required this.roomId,
    required this.callId,
    required this.callType,
    this.callerName = '',
    this.callerUserId = '',
    this.isMeeting = false,
    this.isSupport = false,
    this.title = '',
    this.callerAvatarUrl = '',
  });

  final String roomId;
  final String callId;

  /// `audio` | `video`.
  final String callType;
  final String callerName;
  final String callerUserId;

  /// Men taklif qilingan uchrashuv (`participants[me].status == invited`).
  final bool isMeeting;

  /// Yordam xizmati (operator) qo'ng'irog'i — ism o'rnida "Tezkor Himoya
  /// yordam xizmati".
  final bool isSupport;
  final String title;

  /// Chaqiruvchi rasmi (`participants[].avatar_url`, `CallParticipant.avatarUrl`
  /// qoidasi bilan; '' — bosh harflar).
  final String callerAvatarUrl;

  bool get isVideo => callType == 'video';
  bool get isValid => roomId.isNotEmpty && callId.isNotEmpty;

  /// Qo'ng'iroq turi (`call_notify` va router payload): `support` | `meet` | `chat`.
  String get kind => isSupport ? 'support' : (isMeeting ? 'meet' : 'chat');

  IncomingCall copyWith({String? callerName, bool? isMeeting, String? callerAvatarUrl}) => IncomingCall(
    roomId: roomId,
    callId: callId,
    callType: callType,
    callerName: callerName ?? this.callerName,
    callerUserId: callerUserId,
    isMeeting: isMeeting ?? this.isMeeting,
    isSupport: isSupport,
    title: title,
    callerAvatarUrl: callerAvatarUrl ?? this.callerAvatarUrl,
  );

  Map<String, dynamic> toPayload() => {
    'room_id': roomId,
    'call_id': callId,
    'call_type': callType,
    'caller_name': callerName,
    'caller_user_id': callerUserId,
    'kind': kind,
    'title': title,
    if (callerAvatarUrl.isNotEmpty) 'caller_avatar_url': callerAvatarUrl,
  };

  /// `GET /calls/invited` qatoridan. [isMeeting] — qatorda yo'q: `GET call`
  /// bo'yicha aniqlanadi (web `inviteKind`).
  factory IncomingCall.fromInvite(InvitedCall c, {bool isMeeting = false}) => IncomingCall(
    roomId: c.roomId,
    callId: c.callId,
    callType: c.callType,
    callerName: c.callerName,
    callerUserId: c.callerUserId,
    isMeeting: isMeeting,
    title: c.title,
  );

  factory IncomingCall.fromJson(Map<String, dynamic> j) {
    final call = dict(j['call']);
    final callerUserId = str(pick(j, const ['caller_user_id']) ?? pick(call, const ['caller_user_id'])).trim();
    final parts = mapList(call['participants'], CallParticipant.fromJson);
    // Chaqiruvchi qatori: tashkilotchi, keyin chaqiruvchi ID si.
    CallParticipant? caller;
    for (final p in parts) {
      if (p.role == 'host') {
        caller = p;
        break;
      }
    }
    if (caller == null && callerUserId.isNotEmpty) {
      for (final p in parts) {
        if (p.userId == callerUserId) {
          caller = p;
          break;
        }
      }
    }
    var name = str(pick(j, const ['caller_name']) ?? pick(call, const ['caller_name'])).trim();
    if (name.isEmpty) {
      // Socket hodisasida ism bo'lmasa: tashkilotchi, keyin chaqiruvchi.
      for (final p in parts) {
        if (p.role == 'host' && p.name.isNotEmpty) {
          name = p.name;
          break;
        }
      }
      if (name.isEmpty) {
        for (final p in parts) {
          if (p.userId.isNotEmpty && p.userId == callerUserId && p.name.isNotEmpty) {
            name = p.name;
            break;
          }
        }
      }
    }
    final type = str(pick(call, const ['call_type']) ?? pick(j, const ['call_type'])).trim().toLowerCase();
    final kind = str(j['kind']).trim();
    // Payload'dagi rasm ham ishtirokchi qoidasi bilan (begona sxema tashlanadi).
    var avatar = CallParticipant.fromJson({'avatar_url': j['caller_avatar_url']}).avatarUrl;
    if (avatar.isEmpty) avatar = caller?.avatarUrl ?? '';
    return IncomingCall(
      roomId: str(pick(j, const ['room_id']) ?? pick(call, const ['room_id'])).trim(),
      callId: str(pick(j, const ['call_id']) ?? pick(call, const ['id']) ?? pick(j, const ['id'])).trim(),
      callType: type == 'audio' ? 'audio' : 'video',
      callerName: name,
      callerUserId: callerUserId,
      isMeeting: kind == 'meet',
      isSupport: kind == 'support',
      title: str(pick(j, const ['title']) ?? pick(call, const ['title'])).trim(),
      callerAvatarUrl: avatar,
    );
  }

  @override
  bool operator ==(Object other) => other is IncomingCall && other.roomId == roomId && other.callId == callId;

  @override
  int get hashCode => Object.hash(roomId, callId);
}
