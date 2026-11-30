// «Uchrashuvlar» ko'rinishlari uchun soxta ma'lumot (tarmoqsiz): ro'yxat,
// odam qidiruvi, qo'ng'iroq (ochilmaydi) va soat.
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:tezkor_himoya_app/core/calls/active_call.dart';
import 'package:tezkor_himoya_app/core/calls/call_session.dart';
import 'package:tezkor_himoya_app/core/calls/invite_search.dart';
import 'package:tezkor_himoya_app/core/realtime/user_socket.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/features/meetings/data/meetings_repository.dart';
import 'package:tezkor_himoya_app/features/meetings/data/models/meeting_item.dart';
import 'package:tezkor_himoya_app/features/meetings/logic/meetings_controller.dart';

import 'base_fakes.dart';

/// Ko'rinishdagi "hozir": 2026-11-23, 14:05 (mahalliy).
final previewMeetingsNow = DateTime(2026, 11, 23, 14, 5);

/// Sotuvchi `u-seller` (Dilnoza Rahimova) uchrashuvlari — hamma holat.
List<MeetingItem> previewMeetings({DateTime? now}) {
  final t = now ?? previewMeetingsNow;
  Map<String, dynamic> row(
    String id, {
    required String title,
    String status = 'joined',
    String callStatus = 'active',
    String caller = 'u-seller',
    String callerName = 'Dilnoza Rahimova',
    String type = 'video',
    DateTime? startedAt,
    DateTime? endedAt,
    int duration = 0,
    int people = 3,
    bool? canStartNow,
  }) => {
    'room_id': 'room-$id',
    'call_id': 'call-$id',
    'call_type': type,
    'title': title,
    'caller_name': callerName,
    'caller_user_id': caller,
    'status': status,
    'call_status': callStatus,
    'started_at': (startedAt ?? t.subtract(const Duration(minutes: 14))).toUtc().toIso8601String(),
    'ended_at': endedAt?.toUtc().toIso8601String(),
    'duration_seconds': duration,
    'participant_count': people,
    'can_start_now': canStartNow,
  };
  return MeetingItem.parseList([
    row('live1', title: 'Mehnat nizosi bo\'yicha dastlabki maslahat', people: 4),
    row(
      'live2',
      title: 'Ishonchnoma loyihasini muhokama qilish',
      status: 'invited',
      caller: 'u-op',
      callerName: 'Olim Yo\'ldoshev',
      startedAt: t.subtract(const Duration(minutes: 3)),
      people: 3,
    ),
    row(
      'left',
      title: 'Sud majlisiga tayyorgarlik',
      status: 'left',
      caller: 'u-op',
      callerName: 'Olim Yo\'ldoshev',
      startedAt: t.subtract(const Duration(minutes: 25)),
      people: 5,
    ),
    row(
      'sch1',
      title: 'Mijoz bilan shartnoma shartlari',
      callStatus: 'scheduled',
      startedAt: t.add(const Duration(minutes: 40)),
      people: 2,
    ),
    row(
      'sch2',
      title: 'Hujjatlar to\'plami bo\'yicha uchrashuv',
      callStatus: 'scheduled',
      status: 'invited',
      caller: 'u-op',
      callerName: 'Malika Yusupova',
      startedAt: t.add(const Duration(days: 1, hours: 2)),
      people: 3,
    ),
    row(
      'sch3',
      title: 'Ekspert xulosasi muhokamasi',
      callStatus: 'scheduled',
      status: 'invited',
      caller: 'u-op',
      callerName: 'Malika Yusupova',
      startedAt: t.subtract(const Duration(minutes: 2)),
      canStartNow: false,
    ),
    row(
      'end1',
      title: 'Mijoz bilan birlamchi konsultatsiya',
      callStatus: 'ended',
      startedAt: t.subtract(const Duration(hours: 3)),
      endedAt: t.subtract(const Duration(hours: 2, minutes: 36)),
      duration: 24 * 60 + 12,
      people: 2,
    ),
    row(
      'end2',
      title: 'Shartnoma shartlarini muhokama qilish',
      callStatus: 'ended',
      status: 'left',
      caller: 'u-op',
      callerName: 'Dilnoza Yusupova',
      startedAt: t.subtract(const Duration(days: 1, hours: 4)),
      endedAt: t.subtract(const Duration(days: 1, hours: 3, minutes: 22)),
      duration: 38 * 60,
      people: 4,
    ),
    row(
      'miss',
      title: '',
      type: 'audio',
      callStatus: 'ended',
      status: 'invited',
      caller: 'u-client',
      callerName: 'Aziz Karimov',
      startedAt: t.subtract(const Duration(days: 1, hours: 6)),
      people: 2,
    ),
    row(
      'cancel',
      title: 'Ish bo\'yicha qisqa qo\'ng\'iroq',
      callStatus: 'cancelled',
      startedAt: t.subtract(const Duration(days: 2)),
      people: 2,
    ),
    row(
      'decl',
      title: 'Kechki maslahat',
      callStatus: 'ended',
      status: 'declined',
      caller: 'u-op',
      callerName: 'Olim Yo\'ldoshev',
      startedAt: t.subtract(const Duration(days: 2, hours: 3)),
    ),
  ]);
}

/// Ro'yxat — sobit (tarmoqsiz); qo'shilish va yaratish — soxta sessiya.
class PreviewMeetingsRepo implements MeetingsRepository {
  PreviewMeetingsRepo(this.items);

  final List<MeetingItem> items;

  @override
  Future<List<MeetingItem>> list() async => items;

  static CallSession _session(String roomId, String callId, {bool isCaller = false}) => CallSession(
    sessionId: callId,
    url: 'wss://lk.example',
    token: 'preview',
    room: 'lk-preview',
    callType: 'video',
    roomId: roomId,
    isCaller: isCaller,
  );

  @override
  Future<CallSession> join({
    required String roomId,
    required String callId,
    required String callType,
    String title = '',
    bool isCaller = false,
  }) async => _session(roomId, callId, isCaller: isCaller);

  @override
  Future<CallSession> create({required String me, required List<String> participantIds, required String title}) async =>
      _session('room-new', 'call-new', isCaller: true);
}

/// Odam qidiruvi — sobit ro'yxatdan.
class PreviewInviteSearch implements InviteSearch {
  static const people = [
    InviteCandidate(id: 'u-client', name: 'Aziz Karimov', maskedPhone: '+998 90 *** ** 67', role: InviteRole.client),
    InviteCandidate(id: 'u-adv2', name: 'Akmal Rasulov', role: InviteRole.advokat, publicId: 'TH-48213'),
    InviteCandidate(
      id: 'u-yur',
      name: 'Anvar Toshpo\'latov',
      role: InviteRole.yurist,
      maskedPhone: '+998 93 *** ** 22',
    ),
    InviteCandidate(id: 'u-cl2', name: 'Asal Mirzayeva', role: InviteRole.client, maskedPhone: '+998 97 *** ** 05'),
  ];

  @override
  String get selfId => 'u-seller';

  @override
  Future<List<InviteCandidate>> search(String query, {Iterable<String> exclude = const [], InviteRole? role}) async {
    final q = query.trim().toLowerCase();
    return [
      for (final p in people)
        if (p.name.toLowerCase().contains(q)) p,
    ];
  }
}

/// Qo'ng'iroq ochilmaydi (ko'rinish).
class PreviewNoCall extends ActiveCallController {
  @override
  ActiveCall? build() => null;

  @override
  Future<void> open(CallSession session, {bool instant = false}) async {}
}

/// Uchrashuvlar ko'rinishi uchun soxtalar.
List<Override> meetingsPreviewOverrides({
  List<MeetingItem>? items,
  MeetingsRepository? repo,
  SessionController Function()? session,
}) => [
  sessionProvider.overrideWith(session ?? PreviewSellerSession.new),
  userSocketProvider.overrideWithValue(PreviewUserSocket()),
  meetingsRepositoryProvider.overrideWithValue(repo ?? PreviewMeetingsRepo(items ?? previewMeetings())),
  meetingsClockProvider.overrideWithValue(() => previewMeetingsNow),
  inviteSearchProvider.overrideWith((ref) => PreviewInviteSearch()),
  activeCallProvider.overrideWith(PreviewNoCall.new),
];
