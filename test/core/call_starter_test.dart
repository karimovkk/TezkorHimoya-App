import 'package:dio/dio.dart' show CancelToken;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:tezkor_himoya_app/core/calls/call_starter.dart';
import 'package:tezkor_himoya_app/core/network/api_client.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/session/app_user.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/storage/secure_storage.dart';

// Mijozning buyurtmadan qo'ng'irog'i (2026-11-23): buyurtma bayroqlari (web
// `normMarketOrder`, `callStateOf`), qo'ng'iroq boshlash tartibi va rad
// etilganlar ro'yxati. Tarmoq yo'q — soxta ApiClient.

/// `"METHOD /path"` bo'yicha javob qaytaradi (javob xato tashlashi ham
/// mumkin) va har chaqiruvni tanasi bilan yozib boradi.
class _FakeApi extends ApiClient {
  _FakeApi(this.routes) : super(tokens: SecureStore());

  final Map<String, Object? Function(Object? body)> routes;
  final calls = <String>[];
  final bodies = <Object?>[];

  int count(String call) => calls.where((c) => c == call).length;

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
    final key = '$method $path';
    calls.add(key);
    bodies.add(body);
    final h = routes[key];
    if (h == null) throw ApiError(404, message: 'Not Found');
    return h(body);
  }
}

const _room = 'room-418';
const _list = 'GET /secure-chats/$_room/calls';
const _create = 'POST /secure-chats/$_room/calls';

Map<String, dynamic> _created({String id = 'call-1', String type = 'audio', String caller = 'u-client'}) => {
  'id': id,
  'room_id': _room,
  'call_type': type,
  'status': 'ringing',
  'caller_user_id': caller,
  'livekit_url': 'https://lk.example',
  'livekit_token': 'tok-1',
  'livekit_room': 'lk-$id',
};

Map<String, dynamic> _order([Map<String, dynamic> extra = const {}]) => {
  'id': 'ord-1',
  'status': 'in_progress',
  'payment_status': 'paid',
  'lawyer_user_id': 'u-21',
  'secure_chat_room_id': _room,
  'can_start_chat': true,
  'contact_unlocked': true,
  ...extra,
};

class _Session extends SessionController {
  _Session(this._initial);

  final SessionState _initial;

  @override
  SessionState build() => _initial;

  void become(SessionState s) => state = s;
}

SessionState _signedIn(String id) => SessionState(
  status: AuthStatus.signedIn,
  user: AppUser.fromJson({'id': id, 'role': 'client', 'name': 'Aziz Karimov'}),
);

void main() {
  group('OrderCallFacts.fromOrderJson', () {
    test('room, status, settlement, specialist and the open chat', () {
      final f = OrderCallFacts.fromOrderJson(_order({'status': 'IN_PROGRESS'}));
      expect(f.roomId, _room);
      expect(f.status, 'in_progress');
      expect(f.settled, isTrue);
      expect(f.lawyerUserId, 'u-21');
      expect(f.chatOpen, isTrue);
      expect(f.canCreateCall, isNull, reason: 'the backend did not say');
      expect(f.callsAllowed, isNull);
      expect(f.callTypes, isEmpty);

      // Xona `details` ichida yoki `chat_url` dan; mutaxassis `lawyer.id` dan.
      final nested = OrderCallFacts.fromOrderJson({
        'status': 'paid',
        'payment': {'status': 'succeeded'},
        'lawyer': {'id': 'u-9'},
        'chat_url': '/secure-chats/room-77?x=1',
      });
      expect(nested.roomId, 'room-77');
      expect(nested.settled, isTrue, reason: 'a settled record counts');
      expect(nested.lawyerUserId, 'u-9');
      expect(
        OrderCallFacts.fromOrderJson({
          'details': {'secure_chat_room_id': 'room-5'},
        }).roomId,
        'room-5',
      );
    });

    test('a replacement waiting for acceptance hides the specialist', () {
      final f = OrderCallFacts.fromOrderJson(_order({'waiting_replacement_acceptance': true}));
      expect(f.lawyerUserId, isEmpty);
    });

    test('the chat is shut: no can_start_chat, contact locked or an empty chat_url', () {
      expect(OrderCallFacts.fromOrderJson(_order({'can_start_chat': false})).chatOpen, isFalse);
      expect(OrderCallFacts.fromOrderJson(_order({'contact_unlocked': false})).chatOpen, isFalse);
      expect(OrderCallFacts.fromOrderJson(_order({'chat_url': ''})).chatOpen, isFalse);
      expect(OrderCallFacts.fromOrderJson(_order({'chat_url': '/secure-chats/$_room'})).chatOpen, isTrue);
    });

    test('can_create_call: the flag, its fallbacks and the gates around it (web canCreateCall)', () {
      expect(OrderCallFacts.fromOrderJson(_order({'can_create_call': true})).canCreateCall, isTrue);
      expect(OrderCallFacts.fromOrderJson(_order({'can_create_call': false})).canCreateCall, isFalse);
      // contact_unlocked=false — kontakt hali ochilmagan: qo'ng'iroq yopiq, boshqa nima desa ham.
      expect(
        OrderCallFacts.fromOrderJson(_order({'can_create_call': true, 'contact_unlocked': false})).canCreateCall,
        isFalse,
      );
      // Kalit bor-u, qiymati bo'sh — yo'l yo'q.
      expect(
        OrderCallFacts.fromOrderJson(_order({'can_create_call': true, 'call_create_url': ''})).canCreateCall,
        isFalse,
      );
      expect(OrderCallFacts.fromOrderJson(_order({'call_create_url': ''})).canCreateCall, isFalse);
      expect(
        OrderCallFacts.fromOrderJson(_order({'can_create_call': true, 'call_create_url': '/x'})).canCreateCall,
        isTrue,
      );
      // Bayroq yo'q — `calls_enabled` yoki turlar ro'yxati.
      expect(OrderCallFacts.fromOrderJson(_order({'calls_enabled': true})).canCreateCall, isTrue);
      expect(OrderCallFacts.fromOrderJson(_order({'calls_enabled': false})).canCreateCall, isFalse);
      expect(
        OrderCallFacts.fromOrderJson(
          _order({
            'details': {
              'allowed_call_types': ['video'],
            },
          }),
        ).canCreateCall,
        isTrue,
      );
      expect(OrderCallFacts.fromOrderJson(_order({'allowed_call_types': <String>[]})).canCreateCall, isFalse);
      // Xonasiz — yo'q.
      expect(
        OrderCallFacts.fromOrderJson(_order({'can_create_call': true, 'secure_chat_room_id': ''})).canCreateCall,
        isFalse,
      );
    });

    test('calls_allowed: flag, chat state, call types and calls_disabled (web callsAllowed)', () {
      expect(OrderCallFacts.fromOrderJson(_order({'calls_allowed': false})).callsAllowed, isFalse);
      expect(
        OrderCallFacts.fromOrderJson(
          _order({
            'details': {'calls_allowed': true},
          }),
        ).callsAllowed,
        isTrue,
      );
      expect(
        OrderCallFacts.fromOrderJson(
          _order({
            'chat_state': {'calls_disabled': true},
          }),
        ).callsAllowed,
        isFalse,
      );
      final kinds = OrderCallFacts.fromOrderJson(
        _order({
          'calls_allowed': [' AUDIO ', 'fax'],
        }),
      );
      expect(kinds.callsAllowed, isTrue, reason: 'a non-empty list allows calls');
      expect(kinds.callTypes, ['audio'], reason: 'unknown kinds are dropped, case and spaces ignored');
    });
  });

  group('OrderCallFacts.gate (web callStateOf)', () {
    OrderCallFacts facts({
      String status = 'in_progress',
      bool settled = true,
      bool chatOpen = true,
      bool? create,
      bool? allowed,
      String room = _room,
      List<String> types = const [],
    }) => OrderCallFacts(
      roomId: room,
      status: status,
      settled: settled,
      lawyerUserId: 'u-21',
      chatOpen: chatOpen,
      canCreateCall: create,
      callsAllowed: allowed,
      callTypes: types,
    );

    test('a closed order is closed whatever the flags say', () {
      for (final s in ['completed', 'rated', 'done', 'closed', 'cancelled', 'canceled', 'refunded', 'declined']) {
        expect(facts(status: s, create: true, allowed: true).gate, CallGate.closed, reason: s);
      }
    });

    test('the backend flags decide', () {
      expect(facts(create: true, allowed: true).gate, CallGate.ok);
      expect(facts(create: true).gate, CallGate.ok, reason: 'no calls_allowed — an open order allows');
      expect(facts(create: false).gate, CallGate.unavailable);
      expect(facts(create: false, settled: false).gate, CallGate.notYet);
      expect(facts(create: true, allowed: false).gate, CallGate.unavailable);
      expect(facts(create: true, room: ' ').gate, CallGate.unavailable, reason: 'no room to call in');
      // Bayroq rasmiylashtirilmagan buyurtmada ham ochsa — web kabi: ok.
      expect(facts(create: true, settled: false, chatOpen: false).gate, CallGate.ok);
    });

    test('without flags: settled and the protected chat open', () {
      expect(facts().gate, CallGate.ok);
      expect(facts(chatOpen: false).gate, CallGate.unavailable);
      expect(facts(settled: false).gate, CallGate.notYet);
      expect(facts(settled: false, chatOpen: false).gate, CallGate.notYet);
    });

    test('allowed call types', () {
      final audioOnly = facts(create: true, types: ['audio']);
      expect(audioOnly.allows(video: false), isTrue);
      expect(audioOnly.allows(video: true), isFalse);
      expect(facts().allows(video: true), isTrue, reason: 'no list — both');
      expect(facts(chatOpen: false).allows(video: false), isFalse, reason: 'not ok — none');
    });
  });

  group('CallStartFailure.of', () {
    test('refused (402/403 — hidden for the session), unavailable, offline, aborted and the rest', () {
      for (final s in [402, 403]) {
        expect(CallStartFailure.of(ApiError(s)), CallStartFailure.refused, reason: '$s');
      }
      // Web faqat 403 da yashiradi: topilmadi / qabul qilinmadi — faqat xabar.
      for (final s in [404, 405, 422]) {
        expect(CallStartFailure.of(ApiError(s)), CallStartFailure.unavailable, reason: '$s');
      }
      expect(CallStartFailure.of(ApiError.network()), CallStartFailure.offline);
      expect(CallStartFailure.of(ApiError.aborted()), CallStartFailure.aborted);
      expect(CallStartFailure.of(ApiError(500)), CallStartFailure.failed);
      expect(CallStartFailure.of(ApiError(409)), CallStartFailure.failed);
      expect(CallStartFailure.of(const CallStartException()), CallStartFailure.failed);
      expect(CallStartFailure.of(StateError('x')), CallStartFailure.failed);
    });
  });

  group('CallStarter.start', () {
    final now = DateTime.utc(2026, 11, 23, 10);
    CallStarter starter(_FakeApi api) => CallStarter(api, clock: () => now);

    Future<dynamic> start(CallStarter s, {bool video = false, List<String> invite = const ['u-21']}) => s.start(
      roomId: _room,
      video: video,
      title: 'Ijara shartnomasini tekshirish',
      peerName: 'Dilnoza Rahimova',
      invite: invite,
      me: 'u-client',
    );

    test('a new call rings the specialist: title, type, participants; LiveKit from the answer', () async {
      final api = _FakeApi({
        _list: (_) => {'calls': <Object>[]},
        _create: (_) => _created(),
      });
      final s = await starter(api).start(
        roomId: _room,
        video: false,
        title: 'Ijara shartnomasini tekshirish',
        peerName: 'Dilnoza Rahimova',
        invite: const ['u-21', ' ', 'u-client', 'u-21 '],
        me: 'u-client',
      );
      expect(api.calls, [_list, _create]);
      expect(api.bodies.last, {
        'call_type': 'audio',
        'title': 'Ijara shartnomasini tekshirish',
        'participant_user_ids': ['u-21'],
      });
      expect(s.sessionId, 'call-1');
      expect(s.roomId, _room);
      expect(s.callType, 'audio');
      expect(s.title, 'Dilnoza Rahimova', reason: 'the call screen shows the specialist');
      expect(s.isCaller, isTrue);
      expect(s.canJoin, isTrue);
      expect(s.url, 'wss://lk.example', reason: 'http(s) becomes ws(s)');
      expect(s.token, 'tok-1');
      expect(s.room, 'lk-call-1');
    });

    test('video', () async {
      final api = _FakeApi({_list: (_) => const <Object>[], _create: (_) => _created(type: 'video')});
      final s = await start(starter(api), video: true);
      expect((api.bodies.last! as Map)['call_type'], 'video');
      expect(s.callType, 'video');
      expect(s.isVideo, isTrue);
    });

    test('a nested `call` answer and a missing token: one join-token read', () async {
      final api = _FakeApi({
        _list: (_) => const <Object>[],
        _create: (_) => {
          'call': {'id': 'call-2', 'call_type': 'audio', 'caller_user_id': 'u-client'},
        },
        'GET /secure-chats/$_room/calls/call-2/join-token': (_) => {
          'url': 'wss://lk2.example',
          'token': 'tok-2',
          'room': 'lk-2',
        },
      });
      final s = await start(starter(api));
      expect(api.count('GET /secure-chats/$_room/calls/call-2/join-token'), 1);
      expect(s.sessionId, 'call-2');
      expect(s.canJoin, isTrue);
      expect(s.token, 'tok-2');
      expect(s.url, 'wss://lk2.example');
    });

    test('join-token fails after the call is made: the session comes back (the screen retries)', () async {
      final api = _FakeApi({
        _list: (_) => const <Object>[],
        _create: (_) => {'id': 'call-3', 'call_type': 'audio'},
        'GET /secure-chats/$_room/calls/call-3/join-token': (_) => throw ApiError(500),
      });
      final s = await start(starter(api));
      expect(s.sessionId, 'call-3');
      expect(s.roomId, _room);
      expect(s.canJoin, isFalse);
      expect(s.isCaller, isTrue, reason: 'no caller in the answer — the call is mine');
    });

    test('a refused participant list (422) — once more without it', () async {
      var n = 0;
      final api = _FakeApi({
        _list: (_) => const <Object>[],
        _create: (body) {
          n++;
          if ((body! as Map).containsKey('participant_user_ids')) throw ApiError(422);
          return _created();
        },
      });
      final s = await start(starter(api));
      expect(n, 2);
      expect(api.bodies.last, {'call_type': 'audio', 'title': 'Ijara shartnomasini tekshirish'});
      expect(s.canJoin, isTrue);
    });

    test('errors reach the caller: 422 without a list, 403, no id', () async {
      final validation = _FakeApi({_list: (_) => const <Object>[], _create: (_) => throw ApiError(422)});
      await expectLater(start(starter(validation), invite: const []), throwsA(isA<ApiError>()));
      expect(validation.count(_create), 1);

      final forbidden = _FakeApi({_list: (_) => const <Object>[], _create: (_) => throw ApiError(403)});
      await expectLater(start(starter(forbidden)), throwsA(isA<ApiError>().having((e) => e.status, 'status', 403)));
      expect(forbidden.count(_create), 1, reason: 'a 403 is not retried without the list');

      final empty = _FakeApi({
        _list: (_) => const <Object>[],
        _create: (_) => {'status': 'ringing'},
      });
      await expectLater(start(starter(empty)), throwsA(isA<CallStartException>()));
    });

    test('the specialist is calling in this room: join that call, nothing created', () async {
      final api = _FakeApi({
        _list: (_) => {
          'calls': [
            {
              'id': 'call-old',
              'status': 'ended',
              'caller_user_id': 'u-21',
              'started_at': now.subtract(const Duration(minutes: 9)).toIso8601String(),
            },
            {
              'id': 'call-live',
              'status': 'ringing',
              'call_type': 'video',
              'caller_user_id': 'u-21',
              'started_at': now.subtract(const Duration(seconds: 20)).toIso8601String(),
            },
          ],
        },
        'GET /secure-chats/$_room/calls/call-live/join-token': (_) => {
          'livekit_url': 'wss://lk.example',
          'livekit_token': 'tok-live',
          'livekit_room': 'lk-live',
        },
      });
      final s = await start(starter(api));
      expect(api.count(_create), 0);
      expect(s.sessionId, 'call-live');
      expect(s.isCaller, isFalse, reason: 'hanging up only leaves, the specialist owns it');
      expect(s.callType, 'video', reason: 'the live call keeps its own type');
      expect(s.canJoin, isTrue);
    });

    test('my own stale call (no one joined, over 2 minutes) ends first, then a new one rings', () async {
      final api = _FakeApi({
        _list: (_) => [
          {
            'id': 'call-stale',
            'status': 'active',
            'caller_user_id': 'u-client',
            'started_at': now.subtract(const Duration(minutes: 5)).toIso8601String(),
            'participants': [
              {'user_id': 'u-client', 'status': 'host'},
              {'user_id': 'u-21', 'status': 'invited'},
            ],
          },
        ],
        'POST /secure-chats/$_room/calls/call-stale/end': (_) => <String, dynamic>{},
        _create: (_) => _created(id: 'call-new'),
      });
      final s = await start(starter(api));
      expect(api.calls, [_list, 'POST /secure-chats/$_room/calls/call-stale/end', _create]);
      expect(s.sessionId, 'call-new');
    });

    test('my own fresh call, or one the specialist is in, is joined (not ended)', () async {
      for (final call in [
        {
          'id': 'call-mine',
          'status': 'ringing',
          'caller_user_id': 'u-client',
          'started_at': now.subtract(const Duration(seconds: 30)).toIso8601String(),
        },
        {
          'id': 'call-mine',
          'status': 'active',
          'caller_user_id': 'u-client',
          'started_at': now.subtract(const Duration(minutes: 20)).toIso8601String(),
          'participants': [
            {'user_id': 'u-21', 'status': 'joined'},
          ],
        },
      ]) {
        final api = _FakeApi({
          _list: (_) => [call],
          'GET /secure-chats/$_room/calls/call-mine/join-token': (_) => {'token': 'tok-m', 'url': 'wss://lk.example'},
        });
        final s = await start(starter(api));
        expect(api.count(_create), 0);
        expect(api.calls.where((c) => c.endsWith('/end')), isEmpty);
        expect(s.sessionId, 'call-mine');
        expect(s.isCaller, isTrue);
      }
    });

    test('the live call cannot be joined (403 on join-token): a new call is asked for', () async {
      final api = _FakeApi({
        _list: (_) => [
          {'id': 'call-x', 'status': 'active', 'caller_user_id': 'u-21'},
        ],
        'GET /secure-chats/$_room/calls/call-x/join-token': (_) => throw ApiError(403),
        _create: (_) => _created(id: 'call-y'),
      });
      final s = await start(starter(api));
      expect(s.sessionId, 'call-y');
    });

    test('the backend hands back the specialist\'s live call on create: I join as a participant', () async {
      final api = _FakeApi({_list: (_) => throw ApiError(403), _create: (_) => _created(id: 'call-z', caller: 'u-21')});
      final s = await start(starter(api));
      expect(s.sessionId, 'call-z');
      expect(s.isCaller, isFalse);
    });

    test('the call list unreadable (403/404) — create anyway; offline — the error', () async {
      final missing = _FakeApi({_create: (_) => _created()});
      expect((await start(starter(missing))).sessionId, 'call-1');
      expect(missing.calls, [_list, _create]);

      final offline = _FakeApi({_list: (_) => throw ApiError.network(), _create: (_) => _created()});
      await expectLater(start(starter(offline)), throwsA(isA<ApiError>().having((e) => e.isNetwork, 'network', true)));
      expect(offline.count(_create), 0);
    });

    test('no room — an argument error, nothing sent', () async {
      final api = _FakeApi({});
      await expectLater(
        CallStarter(api).start(roomId: ' ', video: false, title: 'T', peerName: 'P'),
        throwsArgumentError,
      );
      expect(api.calls, isEmpty);
    });

    test('the call title: service, else the work id, else the brand', () {
      expect(CallStarter.orderCallTitle(serviceTitle: ' Maslahat ', workId: 'MP-1'), 'Maslahat');
      expect(CallStarter.orderCallTitle(serviceTitle: '', workId: 'MP-1'), 'MP-1');
      expect(CallStarter.orderCallTitle(serviceTitle: ' ', workId: ''), 'Tezkor Himoya');
    });
  });

  group('callRefusalsProvider', () {
    test('remembers refused rooms for the session; a new account starts clean', () {
      final c = ProviderContainer(overrides: [sessionProvider.overrideWith(() => _Session(_signedIn('u-1')))]);
      addTearDown(c.dispose);
      final sub = c.listen(callRefusalsProvider, (_, _) {});
      addTearDown(sub.close);
      final refusals = c.read(callRefusalsProvider.notifier);
      refusals.refuse(' room-1 ');
      refusals.refuse('room-1');
      refusals.refuse('');
      expect(c.read(callRefusalsProvider), {'room-1'});

      (c.read(sessionProvider.notifier) as _Session).become(_signedIn('u-2'));
      expect(c.read(callRefusalsProvider), isEmpty);
    });
  });
}
