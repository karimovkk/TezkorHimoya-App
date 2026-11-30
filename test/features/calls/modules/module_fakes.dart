import 'dart:async';

import 'package:dio/dio.dart' show CancelToken;
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:tezkor_himoya_app/core/calls/call_session.dart';
import 'package:tezkor_himoya_app/core/calls/invite_search.dart';
import 'package:tezkor_himoya_app/core/network/api_client.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/providers.dart';
import 'package:tezkor_himoya_app/core/realtime/user_socket.dart';
import 'package:tezkor_himoya_app/core/session/app_user.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/storage/secure_storage.dart';
import 'package:tezkor_himoya_app/features/calls/data/models/call_info.dart';
import 'package:tezkor_himoya_app/features/calls/logic/call_controller.dart';
import 'package:tezkor_himoya_app/features/calls/logic/call_data_channel.dart';
import 'package:tezkor_himoya_app/features/calls/logic/call_meta.dart';
import 'package:tezkor_himoya_app/features/calls/logic/call_view_state.dart';
import 'package:tezkor_himoya_app/features/calls/logic/modules/call_clock.dart';

// Qo'ng'iroq modullari testlari uchun soxtalar: tarmoq (ApiClient — haqiqiy
// `CallActionsRepository` yo'llari va tanalari tekshiriladi, production'ga
// so'rov ketmaydi), LiveKit data kanali, qo'ng'iroq holati va boshqaruvchi.

/// Qo'ng'iroq sessiyasi (xona `room-1`, qo'ng'iroq `call-1`).
CallSession moduleSession({bool caller = true, String roomId = 'room-1'}) => CallSession(
  sessionId: 'call-1',
  url: 'wss://lk.example',
  token: 'tok',
  room: 'lk-room',
  callType: 'audio',
  title: 'Dilnoza Rahimova',
  roomId: roomId,
  isCaller: caller,
);

/// Yuborilgan so'rov.
typedef SentCall = ({String method, String path, Object? body});

/// Soxta API: so'rovlar yoziladi, javob — [answers] dan (`'POST /path'` →
/// javob yoki [ApiError]); topilmasa 404.
class FakeCallApi extends ApiClient {
  FakeCallApi() : super(tokens: SecureStore());

  final sent = <SentCall>[];
  final answers = <String, Object? Function(Object? body)>{};

  /// Javobni ushlab turish (bajarilmoqda holatini tekshirish).
  Completer<void>? gate;

  void on(String method, String path, Object? Function(Object? body) answer) => answers['$method $path'] = answer;

  List<String> get routes => [for (final s in sent) '${s.method} ${s.path}'];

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
    final g = gate;
    if (g != null) await g.future;
    final f = answers['$method $path'];
    if (f == null) throw ApiError(404, message: 'Not Found');
    final r = f(body);
    if (r is ApiError) throw r;
    return r;
  }
}

/// Qo'ng'iroq yo'li.
const callPath = '/secure-chats/room-1/calls/call-1';

/// CallSessionOut javobi.
Map<String, dynamic> callJson({
  int max = 60,
  int remaining = 600,
  bool paused = false,
  int pausedRemaining = 0,
  String? pauseExpiresAt,
  bool freeAvailable = true,
  bool freeUsed = false,
  int freeMinutes = 3,
  Map<String, bool> permissions = const {'can_invite': true, 'can_mute': true, 'can_kick': true, 'can_end': true},
  List<Map<String, dynamic>> participants = const [],
  String status = 'active',
}) => {
  'id': 'call-1',
  'room_id': 'room-1',
  'caller_user_id': 'u-adv',
  'call_type': 'audio',
  'status': status,
  'max_duration_minutes': max,
  'remaining_seconds': remaining,
  'paused': paused,
  'paused_remaining_seconds': pausedRemaining,
  'pause_expires_at': ?pauseExpiresAt,
  'free_extension_available': freeAvailable,
  'free_extension_used': freeUsed,
  'free_extension_max_minutes': freeMinutes,
  'permissions': permissions,
  'participants': participants,
};

/// Odatiy ishtirokchilar: advokat (tashkilotchi), mijoz, taklif qilingan yurist.
const people = [
  {'user_id': 'u-adv', 'name': 'Dilnoza Rahimova', 'role': 'host', 'status': 'joined'},
  {'user_id': 'u-client', 'name': 'Aziz Karimov', 'role': 'participant', 'status': 'joined'},
  {'user_id': 'u-3', 'name': 'Javohir Tursunov', 'role': 'participant', 'status': 'invited'},
];

CallInfo callInfo({
  int max = 60,
  int remaining = 600,
  bool paused = false,
  int pausedRemaining = 0,
  String? pauseExpiresAt,
  Map<String, bool>? permissions,
  List<Map<String, dynamic>> participants = people,
  bool freeAvailable = true,
}) => CallInfo.fromJson(
  callJson(
    max: max,
    remaining: remaining,
    paused: paused,
    pausedRemaining: pausedRemaining,
    pauseExpiresAt: pauseExpiresAt,
    participants: participants,
    freeAvailable: freeAvailable,
    permissions: permissions ?? const {'can_invite': true, 'can_mute': true, 'can_kick': true, 'can_end': true},
  ),
);

/// Qo'ng'iroq holati — testdan beriladi; qayta o'qishlar sanaladi.
class FixedMeta extends CallMetaController {
  FixedMeta(super.session, this.initial);

  final CallInfo? initial;

  /// [refresh] chaqiruvlari (boshqaruvchisiz — holat o'zgarmaydi).
  int refreshes = 0;

  @override
  CallInfo? build() => initial;

  @override
  Future<void> refresh() async {
    refreshes++;
    await super.refresh();
  }
}

/// LiveKit data kanali o'rniga: kelgan xabarlarni test beradi, yuborilganlar yoziladi.
class FakeDataChannel extends CallDataChannel {
  final _in = StreamController<CallDataMessage>.broadcast();
  final sentMessages = <Map<String, Object?>>[];

  /// false — kanal yopiq (yuborilmaydi).
  bool open = true;

  @override
  Stream<CallDataMessage> get messages => _in.stream;

  @override
  Future<bool> send(Map<String, Object?> message, {List<String> to = const []}) async {
    if (!open) return false;
    sentMessages.add(message);
    return true;
  }

  /// [from] dan xabar keldi.
  void receive(String from, Map<String, dynamic> data) =>
      _in.add(CallDataMessage(type: data['t']! as String, data: data, from: from));

  @override
  Future<void> dispose() async {
    await _in.close();
  }
}

/// LiveKit'siz qo'ng'iroq boshqaruvchisi: holatni test beradi.
class ScriptedCall extends CallController {
  ScriptedCall(super.session, this.initial);

  final CallViewState initial;

  @override
  CallViewState build() => initial;

  void emit(CallViewState s) => state = s;

  @override
  Future<void> hangUp() async => state = state.copyWith(phase: CallPhase.ended, endedByMe: true);
}

/// Kirgan foydalanuvchi ([permissions] — masalan `meetings.manage`: uchrashuv
/// tashkil eta oladigan advokat; tashqi advokatda yo'q, MOBILE §6).
class SignedInAs extends SessionController {
  SignedInAs(this.id, this.role, this.name, {this.permissions = const []});

  final String id;
  final String role;
  final String name;
  final List<String> permissions;

  @override
  SessionState build() => SessionState(
    status: AuthStatus.signedIn,
    user: AppUser.fromJson({'id': id, 'role': role, 'name': name, 'permissions': permissions}),
  );
}

/// Taklif qidiruvi o'rniga (tarmoqsiz).
class FakeInviteSearch implements InviteSearch {
  FakeInviteSearch(this.people, {this.error});

  final List<InviteCandidate> people;
  Object? error;
  final queries = <String>[];

  @override
  String get selfId => 'u-adv';

  @override
  Future<List<InviteCandidate>> search(String query, {Iterable<String> exclude = const [], InviteRole? role}) async {
    queries.add(query);
    final e = error;
    if (e != null) throw e;
    final q = query.trim().toLowerCase();
    final skip = exclude.toSet();
    return [
      for (final p in people)
        if (!skip.contains(p.id) && (p.name.toLowerCase().contains(q) || p.publicId.contains(q))) p,
    ];
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Advokat (tashkilotchi) yoki mijoz hisobida modullar uchun soxtalar.
/// [socket] — `/ws/users/me` o'rniga (qo'ng'iroq hodisalari; berilmasa —
/// almashtirilmaydi).
List<Override> moduleOverrides({
  required FakeCallApi api,
  required FakeDataChannel data,
  CallInfo? info,
  CallViewState call = const CallViewState(phase: CallPhase.live, micOn: true),
  String me = 'u-adv',
  String role = 'advokat',
  DateTime Function()? now,
  CallController Function(CallSession s)? controller,
  UserSocket? socket,
  List<String> permissions = const [],
}) => [
  apiClientProvider.overrideWithValue(api),
  sessionProvider.overrideWith(
    () => SignedInAs(me, role, me == 'u-adv' ? 'Dilnoza Rahimova' : 'Aziz Karimov', permissions: permissions),
  ),
  callMetaProvider.overrideWith2((s) => FixedMeta(s, info)),
  callDataProvider.overrideWith((ref, s) => data),
  callControllerProvider.overrideWith2(controller ?? (s) => ScriptedCall(s, call)),
  if (now != null) callRoomNowProvider.overrideWithValue(now),
  if (socket != null) userSocketProvider.overrideWithValue(socket),
];
