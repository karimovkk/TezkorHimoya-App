import 'package:dio/dio.dart' show CancelToken;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:tezkor_himoya_app/core/calls/call_starter.dart';
import 'package:tezkor_himoya_app/core/network/api_client.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/providers.dart';
import 'package:tezkor_himoya_app/core/realtime/user_socket.dart';
import 'package:tezkor_himoya_app/core/session/app_user.dart';
import 'package:tezkor_himoya_app/core/session/seller_access.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/storage/secure_storage.dart';
import 'package:tezkor_himoya_app/features/chat/data/models/chat_order_lock.dart';
import 'package:tezkor_himoya_app/features/chat/logic/chat_access.dart';

import '../../../test_preview/fakes/base_fakes.dart' show PreviewUserSocket;

// Xonada qo'ng'iroq boshlash huquqi (2026-11-23): mijoz — faqat o'z
// buyurtmasining xonasida (qulf, buyurtma holati); tashqi advokat/yurist (MOBILE
// §6, `meetings.manage` yo'q) — faqat faol buyurtma xonasida;
// xodim — har qanday xonada; backend rad etgan xona — hech kimga.

class _Session extends SessionController {
  _Session(this._initial);

  final SessionState _initial;

  @override
  SessionState build() => _initial;
}

/// `GET /marketplace/me/orders/{id}` — buyurtma qulfi uchun (har chaqiruv yoziladi).
class _OrdersApi extends ApiClient {
  _OrdersApi(this.orders) : super(tokens: SecureStore());

  final Map<String, Map<String, dynamic>> orders;
  final calls = <String>[];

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
    calls.add('$method $path');
    final id = path.replaceFirst('/marketplace/me/orders/', '');
    final o = orders[id];
    if (method != 'GET' || o == null) throw ApiError(404, message: 'Not Found');
    return o;
  }
}

SessionState _user(
  String role, {
  List<String> permissions = const [],
  List<String> roles = const [],
  SellerAccess? seller,
  bool signedIn = true,
}) => SessionState(
  status: signedIn ? AuthStatus.signedIn : AuthStatus.signedOut,
  user: AppUser.fromJson({'id': 'u-$role', 'role': role, 'roles': roles, 'permissions': permissions}),
  seller: seller,
);

final _client = _user('client');
const _open = ChatOrderLock(chatReadOnly: false, callsAllowed: true);

SellerAccess _cabinet({bool calls = true}) => SellerAccess.fromJson({
  'limited_access': false,
  'available_actions': {'calls': calls, 'secure_chat': true},
});

void main() {
  group('canStartCallsInRoom', () {
    test('client: only in an order room whose lock allows calls', () {
      expect(canStartCallsInRoom(_client, orderId: 'o1', lock: _open), isTrue);
      expect(
        canStartCallsInRoom(_client, orderId: '', lock: _open),
        isFalse,
        reason: 'urgent/other rooms',
      );
      expect(canStartCallsInRoom(_client, orderId: ' ', lock: _open), isFalse);
      expect(canStartCallsInRoom(_client, orderId: 'o1'), isFalse, reason: 'the lock is still loading');
      expect(
        canStartCallsInRoom(
          _client,
          orderId: 'o1',
          lock: const ChatOrderLock(chatReadOnly: false, callsAllowed: false),
        ),
        isFalse,
      );
      expect(
        canStartCallsInRoom(_client, orderId: 'o1', lock: const ChatOrderLock(chatReadOnly: true, callsAllowed: true)),
        isFalse,
        reason: 'a read-only (finished) chat',
      );
    });

    test('client: the order call state, when known, must be ok', () {
      expect(canStartCallsInRoom(_client, orderId: 'o1', lock: _open, gate: CallGate.ok), isTrue);
      for (final g in [CallGate.notYet, CallGate.unavailable, CallGate.closed]) {
        expect(
          canStartCallsInRoom(_client, orderId: 'o1', lock: _open, gate: g),
          isFalse,
          reason: '$g',
        );
      }
      expect(
        canStartCallsInRoom(_client, orderId: 'o1', gate: CallGate.ok),
        isFalse,
        reason: 'no lock yet',
      );
    });

    // MOBILE §6 (2026-11-21): tashqi advokatda `meetings.manage` yo'q —
    // qo'ng'iroq faqat to'langan, faol buyurtma xonasida (va faqat shu mijoz bilan).
    test('external lawyer: only in a paid, active order room whose call state is ok', () {
      final lawyer = _user('advokat', seller: _cabinet());
      expect(canStartCallsInRoom(lawyer, orderId: 'o1', lock: _open, gate: CallGate.ok), isTrue);
      for (final g in [CallGate.notYet, CallGate.unavailable, CallGate.closed, null]) {
        expect(
          canStartCallsInRoom(lawyer, orderId: 'o1', lock: _open, gate: g),
          isFalse,
          reason: '$g',
        );
      }
      expect(
        canStartCallsInRoom(lawyer, orderId: '', lock: _open, gate: CallGate.ok),
        isFalse,
        reason: 'urgent',
      );
      expect(
        canStartCallsInRoom(lawyer, orderId: 'o1', gate: CallGate.ok),
        isFalse,
        reason: 'no lock yet',
      );
      expect(
        canStartCallsInRoom(
          lawyer,
          orderId: 'o1',
          lock: const ChatOrderLock(chatReadOnly: true, callsAllowed: true),
          gate: CallGate.ok,
        ),
        isFalse,
        reason: 'a read-only chat',
      );
      expect(
        canStartCallsInRoom(
          lawyer,
          orderId: 'o1',
          lock: const ChatOrderLock(chatReadOnly: false, callsAllowed: false),
          gate: CallGate.ok,
        ),
        isFalse,
      );
      expect(canStartCallsInRoom(lawyer, orderId: 'o1', lock: _open, gate: CallGate.ok, refused: true), isFalse);
      // Xabarlar yopiq (tasdiqlanmagan yoki `secure_chat: false`) — yo'q.
      final noChat = _user(
        'yurist',
        seller: SellerAccess.fromJson({
          'limited_access': false,
          'available_actions': {'secure_chat': false},
        }),
      );
      expect(canStartCallsInRoom(noChat, orderId: 'o1', lock: _open, gate: CallGate.ok), isFalse);
      final pending = _user('advokat', seller: SellerAccess.fromJson(const {'limited_access': true}));
      expect(canStartCallsInRoom(pending, orderId: 'o1', lock: _open, gate: CallGate.ok), isFalse);
    });

    test('a room the backend refused: nobody', () {
      expect(canStartCallsInRoom(_client, orderId: 'o1', lock: _open, refused: true), isFalse);
      expect(canStartCallsInRoom(_user('call_center'), refused: true), isFalse);
    });

    test('signed out: nobody', () {
      expect(canStartCallsInRoom(_user('client', signedIn: false), orderId: 'o1', lock: _open), isFalse);
      expect(canStartCallsInRoom(const SessionState(), orderId: 'o1', lock: _open), isFalse);
    });

    test('lawyer and staff rules are unchanged (canStartCallsFor)', () {
      // Xodim: call-center roli yoki `meetings.manage` — har qanday xonada.
      expect(canStartCallsInRoom(_user('call_center')), isTrue);
      expect(canStartCallsInRoom(_user('manager', roles: ['call_center_lawyer'])), isTrue);
      expect(canStartCallsInRoom(_user('admin', permissions: ['meetings.manage'])), isTrue);
      // Advokat: `meetings.manage` + kabinetdagi `calls`.
      final lawyer = _user('advokat', permissions: ['meetings.manage'], seller: _cabinet());
      expect(canStartCallsInRoom(lawyer), isTrue);
      expect(canStartCallsInRoom(lawyer, orderId: 'o1', lock: _open), isTrue);
      expect(
        canStartCallsInRoom(_user('advokat', permissions: ['meetings.manage'], seller: _cabinet(calls: false))),
        isFalse,
      );
      // Tashqi advokat (ruxsatsiz): buyurtmaning qo'ng'iroq holati noma'lum — yo'q.
      expect(
        canStartCallsInRoom(
          _user('yurist', seller: _cabinet()),
          orderId: 'o1',
          lock: _open,
        ),
        isFalse,
      );
      // canStartCallsFor o'zi o'zgarmagan.
      expect(canStartCallsFor(_client), isFalse);
      expect(canStartCallsFor(lawyer), isTrue);
    });
  });

  group('chatRoomCanStartCallsProvider', () {
    ProviderContainer container(SessionState s, _OrdersApi api) {
      final c = ProviderContainer(
        overrides: [
          sessionProvider.overrideWith(() => _Session(s)),
          apiClientProvider.overrideWithValue(api),
          userSocketProvider.overrideWithValue(PreviewUserSocket()),
        ],
        retry: (_, _) => null,
      );
      addTearDown(c.dispose);
      return c;
    }

    Future<bool> settle(ProviderContainer c, ChatCallRoom room) async {
      final sub = c.listen(chatRoomCanStartCallsProvider(room), (_, _) {});
      addTearDown(sub.close);
      for (var i = 0; i < 5; i++) {
        await Future<void>.delayed(Duration.zero);
      }
      return c.read(chatRoomCanStartCallsProvider(room));
    }

    test('client in his paid order room: off while the lock loads, on once it allows calls', () async {
      final api = _OrdersApi({
        'o1': {
          'id': 'o1',
          'status': 'in_progress',
          'payment_status': 'paid',
          'secure_chat_room_id': 'room-1',
          'can_start_chat': true,
        },
      });
      final c = container(_client, api);
      const room = (roomId: 'room-1', orderId: 'o1');
      final sub = c.listen(chatRoomCanStartCallsProvider(room), (_, _) {});
      addTearDown(sub.close);
      expect(c.read(chatRoomCanStartCallsProvider(room)), isFalse, reason: 'lock not loaded yet');
      expect(await settle(c, room), isTrue);
      expect(api.calls, ['GET /marketplace/me/orders/o1']);
    });

    test('client: an unpaid order room — no (the order call state is checked, w1-client-calls C)', () async {
      final api = _OrdersApi({
        'o4': {
          'id': 'o4',
          'status': 'in_progress',
          'payment_status': 'pending',
          'secure_chat_room_id': 'room-4',
          'can_start_chat': true,
        },
        'o5': {
          'id': 'o5',
          'status': 'in_progress',
          'payment_status': 'paid',
          'secure_chat_room_id': 'room-5',
          'can_create_call': false,
        },
      });
      final c = container(_client, api);
      expect(await settle(c, (roomId: 'room-4', orderId: 'o4')), isFalse, reason: 'to\'lovdan keyin');
      expect(await settle(c, (roomId: 'room-5', orderId: 'o5')), isFalse, reason: 'can_create_call: false');
    });

    test('client: a completed order or one with calls switched off — no', () async {
      final api = _OrdersApi({
        'o2': {'id': 'o2', 'status': 'completed', 'payment_status': 'paid'},
        'o3': {'id': 'o3', 'status': 'in_progress', 'calls_allowed': false},
      });
      final c = container(_client, api);
      expect(await settle(c, (roomId: 'room-2', orderId: 'o2')), isFalse);
      expect(await settle(c, (roomId: 'room-3', orderId: 'o3')), isFalse);
    });

    test('client: not his order (404) — no', () async {
      final c = container(_client, _OrdersApi({}));
      expect(await settle(c, (roomId: 'room-9', orderId: 'o9')), isFalse);
    });

    test('client: a room the backend refused — no, and the order is not even read', () async {
      final api = _OrdersApi({
        'o1': {'id': 'o1', 'status': 'in_progress'},
      });
      final c = container(_client, api);
      c.read(callRefusalsProvider.notifier).refuse('room-1');
      expect(await settle(c, (roomId: 'room-1', orderId: 'o1')), isFalse);
      expect(api.calls, isEmpty);
    });

    test('client: a room without an order (urgent, support) — no, nothing read', () async {
      final api = _OrdersApi({});
      final c = container(_client, api);
      expect(await settle(c, (roomId: 'room-u', orderId: '')), isFalse);
      expect(api.calls, isEmpty);
    });

    test('lawyer with meetings.manage: yes without reading the order', () async {
      final api = _OrdersApi({});
      final c = container(_user('advokat', permissions: ['meetings.manage'], seller: _cabinet()), api);
      expect(await settle(c, (roomId: 'room-1', orderId: 'o1')), isTrue);
      expect(api.calls, isEmpty);
    });

    test('external lawyer: yes in a paid, active order room that allows calls (one order read)', () async {
      final api = _OrdersApi({
        'o1': {
          'id': 'o1',
          'status': 'in_progress',
          'payment_status': 'paid',
          'secure_chat_room_id': 'room-1',
          'can_create_call': true,
        },
      });
      final c = container(_user('advokat', seller: _cabinet()), api);
      const room = (roomId: 'room-1', orderId: 'o1');
      final sub = c.listen(chatRoomCanStartCallsProvider(room), (_, _) {});
      addTearDown(sub.close);
      expect(c.read(chatRoomCanStartCallsProvider(room)), isFalse, reason: 'lock not loaded yet');
      expect(await settle(c, room), isTrue);
      expect(api.calls, ['GET /marketplace/me/orders/o1']);
    });

    test('external lawyer: unpaid, completed, refunded or calls off — no', () async {
      final api = _OrdersApi({
        'o1': {'id': 'o1', 'status': 'in_progress'},
        'o2': {
          'id': 'o2',
          'status': 'in_progress',
          'payment_status': 'pending',
          'secure_chat_room_id': 'room-2',
          'can_start_chat': true,
        },
        'o3': {'id': 'o3', 'status': 'completed', 'payment_status': 'paid', 'secure_chat_room_id': 'room-3'},
        'o4': {'id': 'o4', 'status': 'refunded', 'payment_status': 'paid', 'secure_chat_room_id': 'room-4'},
        'o5': {
          'id': 'o5',
          'status': 'in_progress',
          'payment_status': 'paid',
          'secure_chat_room_id': 'room-5',
          'can_create_call': false,
        },
      });
      final c = container(_user('yurist', seller: _cabinet()), api);
      for (final id in ['1', '2', '3', '4', '5']) {
        expect(await settle(c, (roomId: 'room-$id', orderId: 'o$id')), isFalse, reason: 'o$id');
      }
    });

    test('external lawyer: a refused room or a room without an order — no, nothing read', () async {
      final api = _OrdersApi({
        'o1': {'id': 'o1', 'status': 'in_progress', 'payment_status': 'paid', 'can_create_call': true},
      });
      final c = container(_user('advokat', seller: _cabinet()), api);
      c.read(callRefusalsProvider.notifier).refuse('room-1');
      expect(await settle(c, (roomId: 'room-1', orderId: 'o1')), isFalse);
      expect(await settle(c, (roomId: 'room-u', orderId: '')), isFalse);
      expect(api.calls, isEmpty);
    });
  });
}
