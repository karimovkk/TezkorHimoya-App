import 'dart:async';

import 'package:dio/dio.dart' show CancelToken;
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:tezkor_himoya_app/core/calls/active_call.dart';
import 'package:tezkor_himoya_app/core/calls/call_session.dart';
import 'package:tezkor_himoya_app/core/calls/invite_search.dart';
import 'package:tezkor_himoya_app/core/network/api_client.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/network/ws_client.dart';
import 'package:tezkor_himoya_app/core/realtime/user_socket.dart';
import 'package:tezkor_himoya_app/core/session/app_user.dart';
import 'package:tezkor_himoya_app/core/session/seller_access.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/storage/secure_storage.dart';
import 'package:tezkor_himoya_app/features/meetings/data/meetings_api.dart';
import 'package:tezkor_himoya_app/features/meetings/data/meetings_repository.dart';
import 'package:tezkor_himoya_app/features/meetings/data/models/meeting_item.dart';
import 'package:tezkor_himoya_app/features/meetings/logic/meetings_controller.dart';

/// Uchrashuvlar testlari uchun soxtalar (tarmoqsiz, LiveKit'siz).

/// Men — advokat `u-adv` (`meetings.manage` bilan, tasdiqlangan).
const meMeetings = 'u-adv';

/// Soat: testlarda bir xil "hozir" (2026-11-23 10:00 UTC).
final meetingsNow = DateTime.utc(2026, 11, 23, 10);

/// `/calls/invited` qatori (JSON).
Map<String, dynamic> meetingJson(
  String id, {
  String status = 'joined',
  String callStatus = 'active',
  String caller = meMeetings,
  String callerName = 'Dilshod Rahimov',
  String title = 'Ish bo\'yicha maslahat',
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
  'started_at': (startedAt ?? meetingsNow.subtract(const Duration(minutes: 12))).toIso8601String(),
  'ended_at': endedAt?.toIso8601String(),
  'duration_seconds': duration,
  'participant_count': people,
  'can_start_now': canStartNow,
};

MeetingItem meeting(
  String id, {
  String status = 'joined',
  String callStatus = 'active',
  String caller = meMeetings,
  String callerName = 'Dilshod Rahimov',
  String title = 'Ish bo\'yicha maslahat',
  String type = 'video',
  DateTime? startedAt,
  DateTime? endedAt,
  int duration = 0,
  int people = 3,
  bool? canStartNow,
}) => MeetingItem.fromJson(
  meetingJson(
    id,
    status: status,
    callStatus: callStatus,
    caller: caller,
    callerName: callerName,
    title: title,
    type: type,
    startedAt: startedAt,
    endedAt: endedAt,
    duration: duration,
    people: people,
    canStartNow: canStartNow,
  ),
);

/// LiveKit ma'lumoti (join-token javobi).
const meetingCreds = {
  'livekit_url': 'https://lk.example/livekit',
  'livekit_token': 'lk-token',
  'livekit_room': 'lk-room',
};

/// Repository o'rniga: chaqiruvlarni yozib oladi.
class FakeMeetingsRepository implements MeetingsRepository {
  FakeMeetingsRepository({List<MeetingItem>? items}) : items = items ?? [];

  List<MeetingItem> items;
  Object? listError;
  Completer<void>? listGate;
  int listCalls = 0;

  final joins = <({String roomId, String callId, String callType, String title, bool isCaller})>[];
  Object? joinError;
  Map<String, dynamic> joinCredsValue = meetingCreds;

  final creates = <({String me, List<String> ids, String title})>[];
  Object? createError;

  @override
  Future<List<MeetingItem>> list() async {
    listCalls++;
    final gate = listGate;
    if (gate != null) await gate.future;
    final e = listError;
    if (e != null) throw e;
    return items;
  }

  @override
  Future<CallSession> join({
    required String roomId,
    required String callId,
    required String callType,
    String title = '',
    bool isCaller = false,
  }) async {
    joins.add((roomId: roomId, callId: callId, callType: callType, title: title, isCaller: isCaller));
    final e = joinError;
    if (e != null) throw e;
    return MeetingsRepository.sessionOf(
      joinCredsValue,
      roomId: roomId,
      callId: callId,
      callType: callType,
      title: title,
      isCaller: isCaller,
    );
  }

  @override
  Future<CallSession> create({required String me, required List<String> participantIds, required String title}) async {
    creates.add((me: me, ids: participantIds, title: title));
    final e = createError;
    if (e != null) throw e;
    return MeetingsRepository.sessionOf(
      meetingCreds,
      roomId: 'room-new',
      callId: 'call-new',
      callType: 'video',
      title: title,
      isCaller: true,
    );
  }
}

/// `/ws/users/me` o'rniga.
class MeetingsSocket implements UserSocket {
  @override
  void setForeground(bool foreground) {}

  final _events = StreamController<Map<String, dynamic>>.broadcast();
  final _reconnected = StreamController<void>.broadcast();

  void emit(Map<String, dynamic> frame) => _events.add(frame);
  void reconnect() => _reconnected.add(null);

  @override
  Stream<Map<String, dynamic>> get events => _events.stream;

  @override
  Stream<Map<String, dynamic>> on(String prefix) =>
      events.where((m) => (m['event'] as String? ?? '').startsWith(prefix));

  @override
  Stream<void> get reconnected => _reconnected.stream;

  @override
  Stream<WsStatus> get statusChanges => const Stream.empty();

  @override
  bool get isOpen => true;

  @override
  void start() {}

  @override
  void stop() {}

  @override
  Future<void> reconnectNow() async {}

  @override
  Future<void> dispose() async {
    await _events.close();
    await _reconnected.close();
  }
}

/// Kirgan advokat. [permissions] — `meetings.manage` va h.k.; [limited] —
/// tasdiqlanmagan; [calls] — kabinetdagi `available_actions.calls`.
class SignedInSeller extends SessionController {
  SignedInSeller({this.permissions = const ['meetings.manage'], this.limited = false, this.calls = true});

  final List<String> permissions;
  final bool limited;
  final bool calls;

  @override
  SessionState build() => meetingsSession(permissions: permissions, limited: limited, calls: calls);
}

SessionState meetingsSession({
  List<String> permissions = const ['meetings.manage'],
  bool limited = false,
  bool calls = true,
  String role = 'advokat',
}) => SessionState(
  status: AuthStatus.signedIn,
  user: AppUser.fromJson({
    'id': meMeetings,
    'role': role,
    'name': 'Dilshod Rahimov',
    'permissions': permissions,
    'account_status': limited ? 'pending' : 'active',
  }),
  seller: role == 'client'
      ? null
      : SellerAccess.fromJson({
          'limited_access': limited,
          'available_actions': {'calls': calls, 'secure_chat': true},
        }),
);

/// Ochilgan qo'ng'iroqlar yoziladi (qo'ng'iroq ekrani va LiveKit'siz).
class FakeActiveCall extends ActiveCallController {
  final opened = <CallSession>[];
  int shown = 0;

  @override
  ActiveCall? build() => null;

  @override
  Future<void> open(CallSession session, {bool instant = false}) async {
    opened.add(session);
  }

  @override
  void showScreen() => shown++;
}

/// Hozir shu qo'ng'iroq ochiq (kichraytirilgan).
class OngoingCall extends FakeActiveCall {
  OngoingCall(this.session);

  final CallSession session;

  @override
  ActiveCall? build() => ActiveCall(id: 1, session: session, screen: false);
}

/// Umumiy soxtalar.
List<Override> meetingsOverrides({
  required FakeMeetingsRepository repo,
  MeetingsSocket? socket,
  FakeActiveCall? calls,
  SessionController Function()? session,
  DateTime Function()? now,
}) => [
  meetingsRepositoryProvider.overrideWithValue(repo),
  userSocketProvider.overrideWithValue(socket ?? MeetingsSocket()),
  sessionProvider.overrideWith(session ?? SignedInSeller.new),
  activeCallProvider.overrideWith(() => calls ?? FakeActiveCall()),
  meetingsClockProvider.overrideWithValue(now ?? () => meetingsNow),
];

/// Tarmoqsiz [ApiClient]: yo'l va usul bo'yicha javob, yuborilgan tanalar yoziladi.
class MeetingsFakeApi extends ApiClient {
  MeetingsFakeApi(this.routes) : super(tokens: SecureStore());

  /// `'POST /secure-chats'` → javob (yoki [ApiError] — tashlanadi).
  final Map<String, Object? Function(Object? body)> routes;
  final sent = <({String method, String path, Object? body})>[];

  @override
  Future<dynamic> send(
    String method,
    String path, {
    Object? body,
    Map<String, dynamic>? query,
    Duration? receiveTimeout,
    Map<String, String>? headers,
    bool authorized = true,
    CancelToken? cancelToken,
  }) async {
    sent.add((method: method, path: path, body: body));
    final r = routes['$method $path']?.call(body) ?? ApiError(404, message: 'Not Found');
    if (r is ApiError) throw r;
    return r;
  }
}

/// [MeetingsFakeApi] bilan haqiqiy repository.
MeetingsRepository meetingsRepoWith(MeetingsFakeApi api) => MeetingsRepository(MeetingsApi(api));

/// Qidiruv o'rniga: ism yoki ID bo'yicha.
class FakeInviteSearch implements InviteSearch {
  FakeInviteSearch(this.people);

  final List<InviteCandidate> people;
  final queries = <String>[];

  @override
  String get selfId => meMeetings;

  @override
  Future<List<InviteCandidate>> search(String query, {Iterable<String> exclude = const [], InviteRole? role}) async {
    queries.add(query);
    final q = query.trim().toLowerCase();
    return [
      for (final p in people)
        if (p.name.toLowerCase().contains(q) || p.id == q) p,
    ];
  }
}
