// Kiruvchi qo'ng'iroq ilovaning ISTALGAN sahifasida (2026-11-21, egasining
// xabari: "call qilinsa faqat chatni ichiga kirganda chiqyapti").
//
// Ikki telefon bitta testda, tarmoqsiz, backend shartnomasiga sodiq soxta
// backend ([_Backend]) orqali:
// - chaqiruvchi — haqiqiy chat qatlami (`ChatRoomController.startCall`, xuddi
//   chat sarlavhasidagi tugma kabi), o'z `ProviderContainer` ida;
// - qabul qiluvchi — haqiqiy `TezkorHimoyaApp`: haqiqiy router (sessiya
//   tiklanadi), `app.dart` dagi `IncomingCallListener → CallLockGate → CallHost
//   → NewOrderAlertHost`, haqiqiy `CallsRepository`; foydalanuvchi bosh sahifada
//   (yoki advokat kabinetida), chatda EMAS.
//
// Backend qoidalari (shartnoma): jiringlash (`/ws/users/me` dagi `call.incoming`,
// `GET /calls/invited`) faqat `participant_user_ids` bilan TAKLIF
// QILINGANLARGA ("qo'ng'iroq boshqa tomonga borishi uchun participant_user_ids
// berilishi kerak" — web `md/LEXGO_BACKEND_ASKS_MARKETPLACE_2026-09-30.md` §13,
// `LEXGO_MARKETPLACE_FIXES_2026-09-30.md` §3); xona a'zolariga — qo'ng'iroq
// qatori (`/secure-chats/<xona>/calls/<id>/join`); rad etish — o'z qatorimga
// `PATCH`, qatnashchi bo'lmasa 404.
//
// Tuzatishdan oldin ilova `{call_type, title}` yuborardi: suhbatdosh taklif
// qilinmagani uchun unga hech narsa kelmasdi — bu testlar o'shanda yiqiladi.
import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart' show CancelToken;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:tezkor_himoya_app/app.dart';
import 'package:tezkor_himoya_app/core/calls/active_call.dart';
import 'package:tezkor_himoya_app/core/calls/call_session.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/launch/launch_service.dart';
import 'package:tezkor_himoya_app/core/live_activity/live_activity_service.dart';
import 'package:tezkor_himoya_app/core/network/api_client.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/network/json_read.dart';
import 'package:tezkor_himoya_app/core/platform/call_device.dart';
import 'package:tezkor_himoya_app/core/platform/call_tones.dart';
import 'package:tezkor_himoya_app/core/providers.dart';
import 'package:tezkor_himoya_app/core/realtime/badges.dart';
import 'package:tezkor_himoya_app/core/realtime/user_socket.dart';
import 'package:tezkor_himoya_app/core/router/app_router.dart';
import 'package:tezkor_himoya_app/core/router/intro_state.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/session/app_user.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/storage/prefs.dart';
import 'package:tezkor_himoya_app/core/storage/secure_storage.dart';
import 'package:tezkor_himoya_app/features/calls/data/call_signal_socket.dart';
import 'package:tezkor_himoya_app/features/calls/data/calls_repository.dart';
import 'package:tezkor_himoya_app/features/calls/logic/call_controller.dart';
import 'package:tezkor_himoya_app/features/calls/logic/incoming_call_watcher.dart';
import 'package:tezkor_himoya_app/features/calls/ui/call_host.dart';
import 'package:tezkor_himoya_app/features/calls/ui/call_screen.dart';
import 'package:tezkor_himoya_app/features/calls/ui/widgets/incoming_call_banner.dart';
import 'package:tezkor_himoya_app/features/chat/data/chat_socket.dart';
import 'package:tezkor_himoya_app/features/chat/logic/chat_room_controller.dart';
import 'package:tezkor_himoya_app/features/chat/logic/chat_rooms_controller.dart';
import 'package:tezkor_himoya_app/features/legal/logic/consent_gate_controller.dart';

import '../../helpers/fake_live_activity.dart';
import '../chat/chat_fakes.dart' show FakeBadges, FakeSocketFactory, FakeWs;
import 'call_fakes.dart';

const _room = 'room-1';
const _client = 'u-client';
const _lawyer = 'u-adv';

final _l = lookupAppLocalizations(const Locale('uz'));

/// Production'dagi qoidalar bilan ishlaydigan backend (xotirada).
class _Backend {
  final users = <String, Map<String, dynamic>>{
    _client: {
      'id': _client,
      'role': 'client',
      'account_status': 'active',
      'name': 'Aziz Karimov',
      'phone': '+998901234567',
      'permissions': ['meetings.manage'],
    },
    _lawyer: {
      'id': _lawyer,
      'role': 'advokat',
      'account_status': 'active',
      'name': 'Dilshod Rahimov',
      'phone': '+998901112233',
      'permissions': ['meetings.manage'],
    },
  };

  /// Buyurtma xonasi: mijoz va advokat.
  late final room = <String, dynamic>{
    'id': _room,
    'status': 'active',
    'client_user_id': _client,
    'seller_user_id': _lawyer,
    'participants': [
      {'user_id': _client, 'name': 'Aziz Karimov', 'role': 'client'},
      {'user_id': _lawyer, 'name': 'Dilshod Rahimov', 'role': 'advokat'},
    ],
  };

  static const members = {_client, _lawyer};

  /// Foydalanuvchi → uning `/ws/users/me` socketi.
  final sockets = <String, FakeUserSocket>{};
  final calls = <String, Map<String, dynamic>>{};

  /// `call.incoming` taklif qilinganlarning socketiga (shartnoma). false —
  /// socket jim (uzilgan, yarim uzilgan): faqat `GET /calls/invited`.
  bool ringSocket = true;

  /// Xona a'zolariga qo'ng'iroq qatori (`secure_chat.message_created`).
  bool callRows = false;
  final log = <String>[];
  int _seq = 0;

  /// So'rovlarni bajaradi ([me] — token egasi).
  Future<dynamic> handle(String me, String method, String path, Object? body) async {
    log.add('$me $method $path');
    final b = dict(body);
    final parts = Uri.parse(path).pathSegments;
    return switch ((method, parts)) {
      ('GET', ['auth', 'me']) => users[me],
      ('GET', ['me', 'navigation']) => {'hidden_page_ids': <String>[]},
      ('GET', ['lawyers', 'me', 'cabinet']) => {
        'limited_access': false,
        'available_actions': {'accept_orders': true, 'secure_chat': true, 'calls': true},
        'new_orders': <Object>[],
      },
      ('GET', ['secure-chats']) => [if (members.contains(me)) _copy(room)],
      ('GET', ['secure-chats', _room]) => _copy(room),
      ('GET', ['secure-chats', _room, 'messages']) => <Object>[],
      ('GET', ['secure-chats', _room, 'calls']) => [for (final c in calls.values) _copy(c)],
      ('POST', ['secure-chats', _room, 'calls']) => _create(me, b),
      ('GET', ['secure-chats', _room, 'calls', final id]) => _read(me, id),
      ('GET', ['secure-chats', _room, 'calls', final id, 'join-token']) => {
        'livekit_url': 'wss://lk.test/livekit',
        'livekit_room': 'lk-$id',
        'livekit_token': 'tok-$me',
      },
      ('PATCH', ['secure-chats', _room, 'calls', final id, 'participants', final user]) => _patch(id, user, b),
      ('POST', ['secure-chats', _room, 'calls', final id, 'end']) => end(me, id),
      ('POST', ['secure-chats', _room, 'calls', _, 'leave']) => <String, dynamic>{},
      ('GET', ['calls', 'invited']) => _invited(me),
      _ => throw ApiError(404, message: 'Not Found'),
    };
  }

  static Map<String, dynamic> _copy(Map<String, dynamic> m) => dict(jsonDecode(jsonEncode(m)));

  String _name(String user) => str(users[user]?['name']);

  List<Map<String, dynamic>> _rows(String callId) => [for (final p in listOf(calls[callId]?['participants'])) dict(p)];

  Map<String, dynamic> _create(String me, Map<String, dynamic> b) {
    final id = 'call-${++_seq}';
    final invited = [
      for (final v in listOf(b['participant_user_ids']))
        if (str(v) != me && users.containsKey(str(v))) str(v),
    ];
    final call = <String, dynamic>{
      'id': id,
      'room_id': _room,
      'caller_user_id': me,
      'call_type': str(b['call_type']),
      'title': str(b['title']),
      'status': 'active',
      'started_at': DateTime.now().toUtc().toIso8601String(),
      'participants': [
        {'user_id': me, 'role': 'host', 'status': 'host', 'name': _name(me)},
        for (final u in invited) {'user_id': u, 'role': 'participant', 'status': 'invited', 'name': _name(u)},
      ],
    };
    calls[id] = call;
    if (ringSocket) {
      for (final u in invited) {
        sockets[u]?.emit({
          'event': 'call.incoming',
          'room_id': _room,
          'call_id': id,
          'caller_user_id': me,
          'caller_name': _name(me),
          'call': {..._copy(call), 'livekit_token': ''},
        });
      }
    }
    if (callRows) {
      for (final u in members) {
        if (u == me) continue;
        sockets[u]?.emit({
          'event': 'secure_chat.message_created',
          'room_id': _room,
          'message': {
            'id': 'm-$id',
            'room_id': _room,
            'sender_user_id': me,
            'message_type': 'call',
            'content': '/secure-chats/$_room/calls/$id/join',
            'filtered_content': '/secure-chats/$_room/calls/$id/join',
            'created_at': DateTime.now().toUtc().toIso8601String(),
          },
        });
      }
    }
    return {
      ..._copy(call),
      'livekit_url': 'wss://lk.test/livekit',
      'livekit_room': 'lk-$id',
      'livekit_token': 'tok-$me',
    };
  }

  Map<String, dynamic> _read(String me, String id) {
    final call = calls[id];
    if (call == null) throw ApiError(404, message: 'Not Found');
    if (!members.contains(me) && !_rows(id).any((p) => p['user_id'] == me)) throw ApiError(403);
    return _copy(call);
  }

  /// O'z qatorimni o'zgartirish (rad etish): qatnashchi bo'lmasa — 404
  /// (taklifsiz qo'ng'iroqda rad etish chaqiruvchiga yetmaydi).
  Map<String, dynamic> _patch(String id, String user, Map<String, dynamic> b) {
    final rows = listOf(calls[id]?['participants']);
    for (final p in rows) {
      final row = p as Map<String, dynamic>;
      if (row['user_id'] != user) continue;
      row['status'] = str(b['status'], str(row['status']));
      sockets[str(calls[id]!['caller_user_id'])]?.emit({
        'event': 'call.participant_updated',
        'room_id': _room,
        'call_id': id,
        'participant_user_id': user,
        'status': row['status'],
        'call': _copy(calls[id]!),
      });
      return _copy(row);
    }
    throw ApiError(404, message: 'Not Found');
  }

  /// Chaqiruvchi tugatdi (`POST .../end`): hammaga `call.ended`.
  Map<String, dynamic> end(String me, String id) {
    final call = calls[id];
    if (call == null) throw ApiError(404, message: 'Not Found');
    call['status'] = 'ended';
    call['ended_at'] = DateTime.now().toUtc().toIso8601String();
    for (final u in {...members, for (final p in _rows(id)) str(p['user_id'])}) {
      if (u == me) continue;
      sockets[u]?.emit({'event': 'call.ended', 'room_id': _room, 'call_id': id, 'call': _copy(call)});
    }
    return _copy(call);
  }

  List<Map<String, dynamic>> _invited(String me) => [
    for (final c in calls.values)
      for (final p in listOf(c['participants']))
        if (dict(p)['user_id'] == me && dict(p)['role'] != 'host')
          {
            'room_id': c['room_id'],
            'call_id': c['id'],
            'call_type': c['call_type'],
            'title': c['title'],
            'caller_user_id': c['caller_user_id'],
            'caller_name': _name(str(c['caller_user_id'])),
            'status': dict(p)['status'],
            'call_status': c['status'],
          },
  ];
}

/// Telefonning ApiClient'i: har so'rov [_Backend] ga (production'ga hech narsa ketmaydi).
class _PhoneApi extends ApiClient {
  _PhoneApi(this.backend, this.me, SecureStore store) : super(tokens: store);

  final _Backend backend;
  final String me;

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
  }) => backend.handle(me, method, path, body);
}

/// Haqiqiy [CallsRepository] (so'rovlar [_Backend] ga), faqat qo'ng'iroq
/// signal socketi soxta — testda hech qanday socket ochilmaydi.
class _Calls extends CallsRepository {
  _Calls(super.client);

  @override
  CallSignalSocket signalSocket(String roomId, String callId) => FakeSignalSocket(roomId: roomId, callId: callId);
}

class _Session extends SessionController {
  _Session(this.user);

  final Map<String, dynamic> user;

  @override
  SessionState build() => SessionState(status: AuthStatus.signedIn, user: AppUser.fromJson(user));
}

class _IntroDone extends IntroDoneController {
  @override
  bool build() => true;
}

/// Ilova endi ochildi: kirish animatsiyasi hali tugamagan (router `/splash` da).
class _IntroPlaying extends IntroDoneController {
  @override
  bool build() => false;
}

class _Consent extends ConsentGateController {
  @override
  ConsentGateStatus build() => ConsentGateStatus.satisfied;
}

class _Badges extends BadgesController {
  @override
  BadgeCounts build() => const BadgeCounts();
}

/// Chaqiruvchi telefoni: chat qatlami (ekransiz) — `startCall` xuddi chat
/// sarlavhasidagi audio/video tugmasi kabi.
class _Caller {
  _Caller(_Backend backend, this.me) {
    final socket = FakeUserSocket();
    backend.sockets[me] = socket;
    container = ProviderContainer(
      retry: (_, _) => null,
      overrides: [
        sessionProvider.overrideWith(() => _Session(backend.users[me]!)),
        apiClientProvider.overrideWithValue(_PhoneApi(backend, me, SecureStore())),
        userSocketProvider.overrideWithValue(socket),
        chatSocketFactoryProvider.overrideWithValue(FakeSocketFactory(FakeWs())),
        badgesProvider.overrideWith(FakeBadges.new),
      ],
    );
    container
      ..listen(chatRoomsProvider, (_, _) {})
      ..listen(chatRoomProvider(_room), (_, _) {});
  }

  final String me;
  late final ProviderContainer container;

  Future<CallSession> call(WidgetTester tester, {bool video = false}) async {
    await _until(tester, () => container.read(chatRoomProvider(_room)).hasValue);
    final started = container
        .read(chatRoomProvider(_room).notifier)
        .startCall(video: video, title: 'Suhbatdosh', callTitle: video ? 'Video qo‘ng‘iroq' : 'Audio qo‘ng‘iroq');
    CallSession? session;
    Object? error;
    unawaited(started.then((s) => session = s, onError: (Object e) => error = e));
    await _until(tester, () => session != null || error != null);
    if (error != null) throw error!;
    return session!;
  }

  void dispose() => container.dispose();
}

/// Qabul qiluvchi telefon: haqiqiy ilova.
typedef _Phone = ({ProviderContainer c, FakeTonesChannel tones});

Future<void> _settle(WidgetTester tester, [Duration frames = const Duration(milliseconds: 400)]) async {
  await tester.pump();
  await settleCall(tester);
  await tester.pump(frames);
  await settleCall(tester);
}

/// [done] bo'lguncha kadrlar (ko'pi bilan ~6 s).
Future<void> _until(WidgetTester tester, bool Function() done) async {
  for (var i = 0; i < 60 && !done(); i++) {
    await tester.pump(const Duration(milliseconds: 100));
    await settleCall(tester, rounds: 1);
  }
  expect(done(), isTrue, reason: 'kutilgan holat kelmadi');
}

Future<_Phone> _boot(WidgetTester tester, _Backend backend, String me, {bool introDone = true}) async {
  tester.view.physicalSize = const Size(393 * 3, 852 * 3);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  SharedPreferences.setMockInitialValues({});
  final prefs = Prefs(await SharedPreferences.getInstance());
  FlutterSecureStorage.setMockInitialValues({
    'access_token': 'acc',
    'refresh_token': 'ref',
    'session_user': jsonEncode(backend.users[me]),
  });
  final store = SecureStore();
  final api = _PhoneApi(backend, me, store);
  final socket = FakeUserSocket();
  backend.sockets[me] = socket;
  final tones = FakeTonesChannel();
  addTearDown(tones.dispose);
  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [
        secureStoreProvider.overrideWithValue(store),
        apiClientProvider.overrideWithValue(api),
        callsRepositoryProvider.overrideWithValue(_Calls(api)),
        userSocketProvider.overrideWithValue(socket),
        callMediaProvider.overrideWithValue(FakeCallMedia()),
        callDeviceProvider.overrideWithValue(CallDevice(enabled: false)),
        callTonesProvider.overrideWithValue(tones.tones),
        liveActivityProvider.overrideWithValue(FakeLiveActivityService()),
        badgesProvider.overrideWith(_Badges.new),
        prefsProvider.overrideWithValue(prefs),
        introDoneProvider.overrideWith(introDone ? _IntroDone.new : _IntroPlaying.new),
        consentGateProvider.overrideWith(_Consent.new),
        launchServiceProvider.overrideWith((ref) {
          final s = LaunchService(live: LiveActivityService(enabled: false), enabled: false);
          ref.onDispose(s.dispose);
          return s;
        }),
      ],
      child: const TezkorHimoyaApp(),
    ),
  );
  await _settle(tester, const Duration(seconds: 1));
  final c = ProviderScope.containerOf(tester.element(find.byType(CallHost)), listen: false);
  expect(c.read(sessionProvider).isSignedIn, isTrue);
  return (c: c, tones: tones);
}

String _path(ProviderContainer c) => c.read(routerProvider).state.uri.path;

/// Banner ekranda: chaqiruvchi ismi va qo'ng'iroq turi.
void _expectBanner({required String name, required String kind}) {
  final banner = find.byType(IncomingCallBanner);
  expect(banner, findsOneWidget);
  expect(find.descendant(of: banner, matching: find.text(name)), findsOneWidget);
  expect(find.descendant(of: banner, matching: find.textContaining(kind)), findsOneWidget);
}

Finder _bannerButton(String label) => find.descendant(
  of: find.byType(IncomingCallBanner),
  matching: find.byWidgetPredicate((w) => w is Semantics && w.properties.label == label),
);

Future<void> _close(WidgetTester tester, _Caller caller) async {
  caller.dispose();
  await tester.pumpWidget(const SizedBox());
  await settleCall(tester);
  // Yopilish so'rovlarining kutish taymerlari (`farewellTimeout` va h.k.).
  await tester.pump(const Duration(seconds: 5));
  await settleCall(tester);
}

void main() {
  testWidgets('client on the Home tab: the lawyer calls from the order chat → banner + ringtone, '
      'an audio call (not a meeting); Decline reaches the caller', (tester) async {
    final backend = _Backend();
    final phone = await _boot(tester, backend, _client);
    expect(_path(phone.c), '/c/home');
    final caller = _Caller(backend, _lawyer);
    phone.tones.clear();

    final session = await caller.call(tester);
    expect(session.isCaller, isTrue);
    expect(
      backend.calls[session.sessionId]!['participants'],
      contains(containsPair('user_id', _client)),
      reason: 'suhbatdosh taklif qilindi (participant_user_ids)',
    );
    await _settle(tester);

    expect(_path(phone.c), '/c/home', reason: 'sahifa almashmaydi — tepada banner');
    expect(phone.c.read(incomingCallWatcherProvider)?.callId, session.sessionId);
    _expectBanner(name: 'Dilshod Rahimov', kind: _l.callsLiveAudio);
    expect(find.textContaining(_l.callsIncomingMeetAudio), findsNothing);
    expect(phone.tones.log, containsAll(['ringtone:on', 'vibrate:ring']));

    await tester.tap(_bannerButton(_l.callsDecline));
    await _settle(tester);
    expect(find.byType(IncomingCallBanner), findsNothing);
    expect(phone.tones.log, contains('stopAll'));
    final mine = [
      for (final p in listOf(backend.calls[session.sessionId]!['participants']))
        if (dict(p)['user_id'] == _client) dict(p),
    ].single;
    expect(mine['status'], 'declined', reason: 'chaqiruvchida "Rad etildi"');
    await _close(tester, caller);
  });

  testWidgets('client on the Home tab, user socket silent: the 15 s GET /calls/invited poll alone rings', (
    tester,
  ) async {
    final backend = _Backend()..ringSocket = false;
    final phone = await _boot(tester, backend, _client);
    final caller = _Caller(backend, _lawyer);
    phone.tones.clear();

    final session = await caller.call(tester, video: true);
    await _settle(tester);
    expect(find.byType(IncomingCallBanner), findsNothing, reason: 'socket jim');

    await tester.pump(IncomingCallWatcher.pollEvery);
    await _settle(tester);
    expect(phone.c.read(incomingCallWatcherProvider)?.callId, session.sessionId);
    _expectBanner(name: 'Dilshod Rahimov', kind: _l.callsLiveVideo);
    expect(phone.tones.log, containsAll(['ringtone:on', 'vibrate:ring']));
    expect(_path(phone.c), '/c/home');
    await _close(tester, caller);
  });

  testWidgets('lawyer on the cabinet (home) tab: the client calls → banner + ringtone', (tester) async {
    final backend = _Backend();
    final phone = await _boot(tester, backend, _lawyer);
    expect(_path(phone.c), '/s/cabinet');
    final caller = _Caller(backend, _client);
    phone.tones.clear();

    final session = await caller.call(tester);
    await _settle(tester);
    expect(phone.c.read(incomingCallWatcherProvider)?.callId, session.sessionId);
    _expectBanner(name: 'Aziz Karimov', kind: _l.callsLiveAudio);
    expect(phone.tones.log, containsAll(['ringtone:on', 'vibrate:ring']));
    expect(_path(phone.c), '/s/cabinet');
    await _close(tester, caller);
  });

  testWidgets('"Accept" on the banner: the ring stops at once, join-token, the call screen opens over the page', (
    tester,
  ) async {
    final backend = _Backend();
    final phone = await _boot(tester, backend, _lawyer);
    final caller = _Caller(backend, _client);
    final session = await caller.call(tester);
    await _settle(tester);
    expect(find.byType(IncomingCallBanner), findsOneWidget);
    phone.tones.clear();

    await tester.tap(_bannerButton(_l.callsAccept));
    await _settle(tester);
    expect(phone.tones.log.first, 'stopAll', reason: 'ohang "Qabul qilish" bilan darhol to‘xtaydi');
    expect(backend.log, contains('$_lawyer GET /secure-chats/$_room/calls/${session.sessionId}/join-token'));
    expect(phone.c.read(activeCallProvider)?.session.sessionId, session.sessionId);
    expect(find.byType(IncomingCallBanner), findsNothing);
    expect(find.byType(CallScreen), findsOneWidget);

    // Suhbat tugadi (signal va `leave` ketadi) — keyin ilova yopiladi.
    unawaited(phone.c.read(activeCallProvider.notifier).hangUp());
    for (var i = 0; i < 40; i++) {
      await tester.pump(const Duration(milliseconds: 100));
      await settleCall(tester, rounds: 1);
    }
    expect(phone.c.read(activeCallProvider), isNull);
    await _close(tester, caller);
  });

  testWidgets('a room call that did not invite me (web chat header) rings from its call row on the user socket', (
    tester,
  ) async {
    final backend = _Backend()..callRows = true;
    final phone = await _boot(tester, backend, _client);
    phone.tones.clear();
    // Web chati: `POST .../calls {call_type, title}` — taklifsiz.
    final created = dict(
      await backend.handle(_lawyer, 'POST', '/secure-chats/$_room/calls', {
        'call_type': 'audio',
        'title': 'Audio qo‘ng‘iroq',
      }),
    );
    await _settle(tester);
    expect(find.byType(IncomingCallBanner), findsNothing, reason: 'call.incoming kelmagan — qisqa kutish');

    await tester.pump(const Duration(seconds: 2));
    await _settle(tester);
    expect(phone.c.read(incomingCallWatcherProvider)?.callId, created['id']);
    _expectBanner(name: 'Dilshod Rahimov', kind: _l.callsLiveAudio);
    expect(phone.tones.log, contains('ringtone:on'));
    expect(_path(phone.c), '/c/home');
    await tester.pumpWidget(const SizedBox());
    await settleCall(tester);
  });

  testWidgets('the caller hangs up while it rings: the ring stops at once and "Missed call — X" shows', (tester) async {
    final backend = _Backend();
    final phone = await _boot(tester, backend, _client);
    final caller = _Caller(backend, _lawyer);
    final session = await caller.call(tester);
    await _settle(tester);
    expect(find.byType(IncomingCallBanner), findsOneWidget);
    phone.tones.clear();

    backend.end(_lawyer, session.sessionId);
    await _settle(tester);
    expect(find.byType(IncomingCallBanner), findsNothing);
    expect(phone.tones.log, contains('stopAll'));
    expect(find.text(_l.callRingMissedFrom('Dilshod Rahimov')), findsOneWidget);
    await _close(tester, caller);
  });

  testWidgets(
    'the app opens while it rings (splash, intro): it rings right after the intro, not at the next 15 s poll',
    (tester) async {
      final backend = _Backend();
      // Chaqiruv ilova ochilishidan oldin (socket hali yo'q — faqat taklif qatori).
      final created = dict(
        await backend.handle(_lawyer, 'POST', '/secure-chats/$_room/calls', {
          'call_type': 'audio',
          'title': 'Audio qo‘ng‘iroq',
          'participant_user_ids': [_client],
        }),
      );
      final phone = await _boot(tester, backend, _client, introDone: false);
      expect(_path(phone.c), Routes.splash);
      expect(find.byType(IncomingCallBanner), findsNothing, reason: 'ochilish ekranida jiringlamaydi');

      phone.c.read(introDoneProvider.notifier).done();
      await _settle(tester);
      expect(_path(phone.c), Routes.clientHome);
      await tester.pump(const Duration(seconds: 1));
      await _settle(tester);
      expect(phone.c.read(incomingCallWatcherProvider)?.callId, created['id']);
      _expectBanner(name: 'Dilshod Rahimov', kind: _l.callsLiveAudio);
      expect(phone.tones.log, containsAll(['ringtone:on', 'vibrate:ring']));
      await tester.pumpWidget(const SizedBox());
      await settleCall(tester);
      await tester.pump(const Duration(seconds: 5));
    },
  );
}
