import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tezkor_himoya_app/core/network/api_client.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/realtime/user_socket.dart';
import 'package:tezkor_himoya_app/core/session/app_user.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/features/calls/data/calls_repository.dart';
import 'package:tezkor_himoya_app/features/calls/data/models/call_info.dart';
import 'package:tezkor_himoya_app/features/calls/data/models/incoming_call.dart';
import 'package:tezkor_himoya_app/features/calls/data/models/invited_call.dart';
import 'package:tezkor_himoya_app/features/calls/logic/incoming_call_watcher.dart';
import 'package:tezkor_himoya_app/features/calls/logic/incoming_ring_controller.dart';
import 'package:tezkor_himoya_app/features/calls/logic/ring_rules.dart';
import 'package:tezkor_himoya_app/features/calls/logic/waiting_call.dart';

/// `/ws/users/me` o'rniga: test hodisalarni o'zi yuboradi (qolgan a'zolar
/// ishlatilmaydi — `noSuchMethod`, interfeys kengaysa ham test buzilmaydi).
class _Socket implements UserSocket {
  final _events = StreamController<Map<String, dynamic>>.broadcast();
  final _reconnects = StreamController<void>.broadcast();

  void emit(Map<String, dynamic> e) => _events.add(e);
  void reconnect() => _reconnects.add(null);

  @override
  Stream<Map<String, dynamic>> get events => _events.stream;

  @override
  Stream<void> get reconnected => _reconnects.stream;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Qo'ng'iroq API'si o'rniga (tarmoqsiz). Har chaqiruvda 403 "jim"miligi yoziladi.
class _Repo implements CallsRepository {
  /// `GET /calls/invited` javoblari navbat bilan: ro'yxat, [ApiError] yoki
  /// kechikkan javob (`Future`). Navbat bo'shasa — [invites].
  final invitedQueue = <Object>[];
  List<InvitedCall> invites = const [];
  int invitedCalls = 0;
  final silentInvited = <bool>[];

  /// `GET call` javobi ([CallInfo] yoki [ApiError]).
  Object callReply = ApiError(404);
  int callCalls = 0;
  final silentCall = <bool>[];
  final silentDecline = <bool>[];

  @override
  Future<List<InvitedCall>> invited() async {
    invitedCalls++;
    silentInvited.add(ApiClient.forbiddenSilenced);
    final next = invitedQueue.isNotEmpty ? invitedQueue.removeAt(0) : invites;
    if (next is ApiError) throw next;
    if (next is Future<List<InvitedCall>>) return next;
    return next as List<InvitedCall>;
  }

  @override
  Future<CallInfo> call(String roomId, String callId) async {
    callCalls++;
    silentCall.add(ApiClient.forbiddenSilenced);
    final reply = callReply;
    if (reply is ApiError) throw reply;
    return reply as CallInfo;
  }

  @override
  Future<void> decline(String roomId, String callId, String userId) async =>
      silentDecline.add(ApiClient.forbiddenSilenced);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

SessionState _signedIn(String id) =>
    SessionState(status: AuthStatus.signedIn, user: AppUser.fromJson({'id': id, 'role': 'client', 'name': 'Aziz'}));

class _Session extends SessionController {
  @override
  SessionState build() => _signedIn('me');

  void switchTo(String id) => state = _signedIn(id);
}

/// `GET /calls/invited` qatori (production shakli).
InvitedCall _row({
  String callId = 'call-1',
  String status = 'invited',
  String callStatus = 'active',
  String caller = 'u-adv',
}) => InvitedCall.fromJson({
  'room_id': 'room-1',
  'call_id': callId,
  'call_type': 'audio',
  'caller_name': 'Dilshod Rahimov',
  'caller_user_id': caller,
  'status': status,
  'call_status': callStatus,
});

/// `GET call`: [mine] — mening ishtirokchi holatim (null — ro'yxatda yo'qman,
/// taklifsiz chat qo'ng'irog'i); [others] — yana kimlar (guruh — uchrashuv).
CallInfo _info({String? mine, String status = 'active', Map<String, String> others = const {}, String? started}) =>
    CallInfo.fromJson({
      'id': 'call-1',
      'room_id': 'room-1',
      'status': status,
      'call_type': 'audio',
      'caller_user_id': 'u-adv',
      'started_at': ?started,
      'participants': [
        {'user_id': 'u-adv', 'status': 'host', 'role': 'host', 'name': 'Dilshod Rahimov'},
        if (mine != null) {'user_id': 'me', 'status': mine},
        for (final e in others.entries) {'user_id': e.key, 'status': e.value},
      ],
    });

/// `call.incoming` (socketdan jiringlash).
Map<String, dynamic> _ring({String callId = 'call-1'}) => {
  'event': 'call.incoming',
  'room_id': 'room-1',
  'call_id': callId,
  'caller_user_id': 'u-adv',
  'caller_name': 'Dilshod Rahimov',
  'call': {
    'id': callId,
    'room_id': 'room-1',
    'status': 'active',
    'call_type': 'audio',
    'participants': [
      {'user_id': 'u-adv', 'status': 'host', 'role': 'host', 'name': 'Dilshod Rahimov'},
    ],
  },
};

const _call = IncomingCall(roomId: 'room-1', callId: 'call-1', callType: 'audio', callerName: 'Dilshod Rahimov');

class _Harness {
  _Harness(FakeAsync async, {void Function(_Repo repo)? setup}) {
    setup?.call(repo);
    container = ProviderContainer(
      retry: (_, _) => null,
      overrides: [
        sessionProvider.overrideWith(_Session.new),
        userSocketProvider.overrideWithValue(socket),
        callsRepositoryProvider.overrideWithValue(repo),
      ],
    );
    container.listen(incomingCallWatcherProvider, (_, _) {});
    async.flushMicrotasks();
  }

  final repo = _Repo();
  final socket = _Socket();
  late final ProviderContainer container;

  IncomingCall? get ringing => container.read(incomingCallWatcherProvider);
  IncomingCallWatcher get watcher => container.read(incomingCallWatcherProvider.notifier);
  _Session get session => container.read(sessionProvider.notifier) as _Session;

  void dispose(FakeAsync async) {
    container.dispose();
    async.flushMicrotasks();
  }
}

void main() {
  group('IncomingCallWatcher poll', () {
    test('403 is temporary: 30 s, 1 min, then every 2 min; success resets the 15 s cadence; silent', () {
      fakeAsync((async) {
        final h = _Harness(
          async,
          setup: (r) => r.invitedQueue.addAll([ApiError(403), ApiError(403), ApiError(503), ApiError.network()]),
        );
        expect(h.repo.invitedCalls, 1);

        async.elapse(const Duration(seconds: 29));
        expect(h.repo.invitedCalls, 1, reason: '15 s lik davriy so\'rov kutadi');
        async.elapse(const Duration(seconds: 1));
        expect(h.repo.invitedCalls, 2);

        async.elapse(const Duration(seconds: 59));
        expect(h.repo.invitedCalls, 2);
        async.elapse(const Duration(seconds: 1));
        expect(h.repo.invitedCalls, 3);

        async.elapse(const Duration(seconds: 119));
        expect(h.repo.invitedCalls, 3);
        async.elapse(const Duration(seconds: 1));
        expect(h.repo.invitedCalls, 4);

        // To'rtinchi xato — kutish 2 daqiqadan oshmaydi; keyin muvaffaqiyat.
        async.elapse(const Duration(seconds: 120));
        expect(h.repo.invitedCalls, 5);
        async.elapse(const Duration(seconds: 15));
        expect(h.repo.invitedCalls, 6, reason: 'yana har 15 s');

        expect(h.repo.silentInvited, everyElement(isTrue), reason: '403 sessiyaga hodisa yubormaydi');
        h.dispose(async);
      });
    });

    test('401, 429 and 5xx are temporary as well', () {
      for (final status in [401, 429, 500]) {
        fakeAsync((async) {
          final h = _Harness(async, setup: (r) => r.invitedQueue.add(ApiError(status)));
          expect(h.repo.invitedCalls, 1);
          async.elapse(const Duration(seconds: 30));
          expect(h.repo.invitedCalls, 2, reason: '$status');
          h.dispose(async);
        });
      }
    });

    test('404 / 405 / 501 switch the poll off until the user changes', () {
      for (final status in [404, 405, 501]) {
        fakeAsync((async) {
          final h = _Harness(async, setup: (r) => r.invitedQueue.add(ApiError(status)));
          expect(h.repo.invitedCalls, 1);
          async.elapse(const Duration(minutes: 10));
          h.watcher.setForeground(true);
          h.socket.reconnect();
          async.flushMicrotasks();
          expect(h.repo.invitedCalls, 1, reason: '$status — yo\'l yo\'q');

          // Riverpod bog'liq providerni nol taymerda qayta quradi.
          h.session.switchTo('me-2');
          async.elapse(Duration.zero);
          expect(h.repo.invitedCalls, 2, reason: 'yangi foydalanuvchi — yana yoqiladi');
          h.dispose(async);
        });
      }
    });

    test('app back, socket reconnect and invite nudges poll at once even while waiting to retry', () {
      fakeAsync((async) {
        final h = _Harness(async, setup: (r) => r.invitedQueue.addAll([ApiError(403), ApiError(403)]));
        expect(h.repo.invitedCalls, 1);

        async.elapse(const Duration(seconds: 5));
        h.watcher.setForeground(true);
        async.flushMicrotasks();
        expect(h.repo.invitedCalls, 2);

        async.elapse(const Duration(seconds: 5));
        h.socket.emit({'event': 'urgent_advokat.meeting_created'});
        async.flushMicrotasks();
        expect(h.repo.invitedCalls, 3, reason: 'muvaffaqiyat — kutish bekor');

        async.elapse(const Duration(seconds: 5));
        expect(h.repo.invitedCalls, 4, reason: 'davriy so\'rov qaytdi (15 s)');
        h.socket.reconnect();
        async.flushMicrotasks();
        expect(h.repo.invitedCalls, 5);
        h.dispose(async);
      });
    });

    test('a pending row rings; the kind comes from GET call (group = meeting, 1:1 = call, unreadable = meeting)', () {
      final cases = <Object, bool>{
        // Ilova chat qo'ng'irog'ida suhbatdoshni taklif qiladi — ikki kishilik taklif oddiy qo'ng'iroq.
        _info(mine: 'invited'): false,
        _info(mine: 'invited', others: {'u-3': 'invited'}): true,
        _info(): false,
        ApiError(403): true,
        ApiError(500): false,
      };
      cases.forEach((reply, meeting) {
        fakeAsync((async) {
          final h = _Harness(
            async,
            setup: (r) => r
              ..invites = [_row()]
              ..callReply = reply,
          );
          final ring = h.ringing;
          expect(ring, isNotNull);
          expect(ring!.callId, 'call-1');
          expect(ring.callerUserId, 'u-adv');
          expect(ring.isMeeting, meeting, reason: '$reply');
          expect(h.repo.silentCall, everyElement(isTrue));
          h.dispose(async);
        });
      });
    });

    test('my own call, finished or dismissed rows never ring', () {
      fakeAsync((async) {
        final h = _Harness(
          async,
          setup: (r) => r.invites = [
            _row(callId: 'mine', caller: 'me'),
            _row(callId: 'ended', callStatus: 'ended'),
            _row(callId: 'joined', status: 'joined'),
          ],
        );
        expect(h.ringing, isNull);
        expect(h.repo.callCalls, 0);

        h.watcher.settle('next');
        h.repo.invites = [_row(callId: 'next')];
        async.elapse(const Duration(seconds: 15));
        expect(h.ringing, isNull, reason: 'rad etilgan qo\'ng\'iroq qayta jiringlamaydi');
        h.dispose(async);
      });
    });

    // MOBILE §7.3: uchrashuv 60 s da tugatilmaydi — taklif `/calls/invited` da
    // ochiq qoladi. Jiringlash tugagach shu sessiyada qayta jiringlamaydi
    // (qaytish yo'li — "Qo'shilish": xabar va bildirishnoma).
    test('a meeting that rang out stays pending on the backend: the poll does not ring it again this session', () {
      fakeAsync((async) {
        final h = _Harness(
          async,
          setup: (r) => r
            ..invites = [_row()]
            ..callReply = _info(mine: 'invited', others: {'u-3': 'joined'}),
        );
        expect(h.ringing?.isMeeting, isTrue);
        h.watcher.settle('call-1', reason: RingEndReason.missed);
        expect(h.ringing, isNull);
        expect(h.watcher.endReasonOf('call-1'), RingEndReason.missed);
        final calls = h.repo.callCalls;
        async.elapse(const Duration(seconds: 61));
        expect(h.repo.invitedCalls, greaterThan(1), reason: 'the poll keeps running');
        expect(h.ringing, isNull, reason: 'the open invitation does not ring twice');
        expect(h.repo.callCalls, calls, reason: 'a settled row is not even read');
        h.dispose(async);

        // BLOKLANGAN (backend savoli 15): ilova qayta ochilsa (yangi sessiya)
        // ochiq taklif yana jiringlaydi — `/calls/invited` qatorida taklif vaqti
        // yoki "jiringlash tugagan" belgisi yo'q, maydon o'ylab chiqarilmaydi.
        final again = _Harness(
          async,
          setup: (r) => r
            ..invites = [_row()]
            ..callReply = _info(mine: 'invited', others: {'u-3': 'joined'}),
        );
        expect(again.ringing?.callId, 'call-1');
        again.dispose(async);
      });
    });

    test('while ringing, the poll ends the ring once the row says it is over; missing or pending keeps it', () {
      fakeAsync((async) {
        final h = _Harness(async);
        h.socket.emit(_ring());
        async.flushMicrotasks();
        expect(h.ringing?.callId, 'call-1');

        h.repo.invites = [_row()];
        async.elapse(const Duration(seconds: 15));
        expect(h.ringing, isNotNull, reason: 'hali kutilyapti');

        h.repo.invites = [_row(callId: 'other')];
        async.elapse(const Duration(seconds: 15));
        expect(h.ringing, isNotNull, reason: 'ro\'yxatda yo\'q — aniq emas, yopilmaydi');

        h.repo.invites = [_row(status: 'joined')];
        async.elapse(const Duration(seconds: 15));
        expect(h.ringing, isNull, reason: 'boshqa qurilmada qabul qilindi');

        // Hal bo'lgan qo'ng'iroq qayta jiringlamaydi.
        h.socket.emit(_ring());
        async.flushMicrotasks();
        expect(h.ringing, isNull);
        h.dispose(async);
      });
    });

    test('an ended call in the list ends the ring too', () {
      fakeAsync((async) {
        final h = _Harness(async);
        h.socket.emit(_ring());
        async.flushMicrotasks();
        h.repo.invites = [_row(callStatus: 'ended')];
        async.elapse(const Duration(seconds: 15));
        expect(h.ringing, isNull);
        h.dispose(async);
      });
    });

    test('a poll still in flight when the user changes is ignored', () {
      fakeAsync((async) {
        final late = Completer<List<InvitedCall>>();
        final h = _Harness(async, setup: (r) => r.invitedQueue.add(late.future));
        expect(h.repo.invitedCalls, 1);

        h.session.switchTo('me-2');
        async.elapse(Duration.zero);
        expect(h.repo.invitedCalls, 2, reason: 'yangi foydalanuvchi uchun darhol');

        late.complete([_row()]);
        async.flushMicrotasks();
        expect(h.ringing, isNull, reason: 'eski hisobning taklifi yangi hisobda jiringlamaydi');
        h.dispose(async);
      });
    });

    test('a row whose GET call says it is over (or answered) does not ring and is not read again', () {
      for (final reply in [_info(status: 'ended'), _info(mine: 'joined'), _info(mine: 'declined')]) {
        fakeAsync((async) {
          final h = _Harness(
            async,
            setup: (r) => r
              ..invites = [_row()]
              ..callReply = reply,
          );
          expect(h.ringing, isNull, reason: '${reply.status} ${reply.participant('me')?.status}');
          expect(h.repo.callCalls, 1);
          async.elapse(const Duration(seconds: 15));
          expect(h.repo.callCalls, 1, reason: 'hal bo‘lgan qator qayta o‘qilmaydi');
          h.dispose(async);
        });
      }
    });
  });

  // 2026-11-21 (egasi: "call qilinsa faqat chatni ichiga kirganda chiqyapti"):
  // taklif qilinmagan xona a'zosiga `call.incoming` kelmaydi — bilvosita
  // belgidan (chatdagi qo'ng'iroq qatori, `call.created`) `GET call` bilan.
  group('IncomingCallWatcher hints (room call that did not invite me)', () {
    final fresh = DateTime.now().toUtc().subtract(const Duration(seconds: 3)).toIso8601String();
    Map<String, dynamic> callRow({String sender = 'u-adv', String callId = 'call-1'}) => {
      'event': 'secure_chat.message_created',
      'room_id': 'room-1',
      'message': {
        'id': 'm-$callId',
        'room_id': 'room-1',
        'sender_user_id': sender,
        'message_type': 'call',
        'content': '/secure-chats/room-1/calls/$callId/join',
        'created_at': fresh,
      },
    };

    test('a call row from the other side rings after the short wait, as a call; GET call is silent', () {
      fakeAsync((async) {
        final h = _Harness(async, setup: (r) => r.callReply = _info(started: fresh));
        h.socket.emit(callRow());
        async.flushMicrotasks();
        expect(h.ringing, isNull, reason: 'avval call.incoming kutiladi');
        expect(h.repo.callCalls, 0);

        async.elapse(RingRules.hintDelay);
        final ring = h.ringing;
        expect(ring?.callId, 'call-1');
        expect(ring?.roomId, 'room-1');
        expect(ring?.callerUserId, 'u-adv');
        expect(ring?.callerName, 'Dilshod Rahimov');
        expect(ring?.isMeeting, isFalse);
        expect(h.repo.silentCall, [isTrue]);
        h.dispose(async);
      });
    });

    test('call.created on the user socket rings the same way', () {
      fakeAsync((async) {
        final h = _Harness(async, setup: (r) => r.callReply = _info(started: fresh));
        h.socket.emit({
          'event': 'call.created',
          'room_id': 'room-1',
          'call': {'id': 'call-1', 'room_id': 'room-1', 'caller_user_id': 'u-adv', 'status': 'ringing'},
        });
        async.elapse(RingRules.hintDelay);
        expect(h.ringing?.callId, 'call-1');
        h.dispose(async);
      });
    });

    test('call.incoming during the wait wins: one ring, no GET call', () {
      fakeAsync((async) {
        final h = _Harness(async, setup: (r) => r.callReply = _info(started: fresh));
        h.socket.emit(callRow());
        async.elapse(const Duration(milliseconds: 400));
        h.socket.emit(_ring());
        async.flushMicrotasks();
        expect(h.ringing?.callId, 'call-1');
        async.elapse(RingRules.hintDelay);
        expect(h.repo.callCalls, 0);
        expect(h.ringing?.callId, 'call-1');
        h.dispose(async);
      });
    });

    test('never rings for my own call, an ended, answered or old call, or one I already settled', () {
      final cases = <String, ({Map<String, dynamic> event, Object reply})>{
        'my own row': (event: callRow(sender: 'me'), reply: _info(started: fresh)),
        'ended': (event: callRow(), reply: _info(status: 'ended', started: fresh)),
        'declined': (event: callRow(), reply: _info(mine: 'declined', started: fresh)),
        'joined elsewhere': (event: callRow(), reply: _info(mine: 'joined', started: fresh)),
        'old': (
          event: callRow(),
          reply: _info(started: DateTime.now().toUtc().subtract(const Duration(minutes: 5)).toIso8601String()),
        ),
        'not found': (event: callRow(), reply: ApiError(404)),
      };
      cases.forEach((name, c) {
        fakeAsync((async) {
          final h = _Harness(async, setup: (r) => r.callReply = c.reply);
          h.socket.emit(c.event);
          async.elapse(RingRules.hintDelay * 2);
          expect(h.ringing, isNull, reason: name);
          h.dispose(async);
        });
      });

      fakeAsync((async) {
        final h = _Harness(async, setup: (r) => r.callReply = _info(started: fresh));
        h.watcher.settle('call-1');
        h.socket.emit(callRow());
        async.elapse(RingRules.hintDelay * 2);
        expect(h.ringing, isNull, reason: 'rad etilgan');
        expect(h.repo.callCalls, 0);
        h.dispose(async);
      });
    });

    test('GET call 403 (not a room member — a meeting invite) falls back to /calls/invited', () {
      fakeAsync((async) {
        final h = _Harness(
          async,
          setup: (r) => r
            ..invitedQueue.add(<InvitedCall>[])
            ..invites = [_row()]
            ..callReply = ApiError(403),
        );
        expect(h.ringing, isNull);
        h.socket.emit({
          'event': 'notification.created',
          'notification': {
            'data': {'event': 'meeting_invite', 'room_id': 'room-1', 'call_id': 'call-1'},
          },
        });
        async.elapse(RingRules.hintDelay);
        expect(h.ringing?.callId, 'call-1');
        expect(h.ringing?.isMeeting, isTrue);
        expect(h.repo.invitedCalls, 2);
        h.dispose(async);
      });
    });

    test('busy means a call is on — not a call screen still closing (it rang as call-waiting forever)', () {
      fakeAsync((async) {
        final h = _Harness(async);
        // Oldingi qo'ng'iroq boshqaruvchisi hali yopilmagan (ekran yopilish
        // animatsiyasi), lekin qo'ng'iroq tugagan — activeCallProvider null.
        h.watcher.callStarted('old');
        h.socket.emit(_ring());
        async.flushMicrotasks();
        expect(h.ringing?.callId, 'call-1');
        expect(h.container.read(waitingCallProvider), isNull);
        h.dispose(async);
      });
    });
  });

  group('IncomingRingController recheck', () {
    test('GET call 403 (not a room member): status from /calls/invited, later checks skip GET call', () {
      fakeAsync((async) {
        // Kuzatuvchining birinchi so'rovi — yo'l yo'q (o'zi jiringlatmasin).
        final h = _Harness(
          async,
          setup: (r) => r
            ..invitedQueue.add(ApiError(404))
            ..invites = [_row()]
            ..callReply = ApiError(403),
        );
        h.container.listen(incomingRingProvider(_call), (_, _) {});
        async.flushMicrotasks();
        var ring = h.container.read(incomingRingProvider(_call));
        expect(ring.phase, RingPhase.ringing);
        expect(ring.isMeeting, isTrue, reason: 'xona a\'zosi emasman — uchrashuv');
        expect(h.repo.callCalls, 1);

        async.elapse(const Duration(seconds: 15));
        expect(h.repo.callCalls, 1, reason: 'keyingi tekshiruvlar /calls/invited orqali');
        expect(h.container.read(incomingRingProvider(_call)).phase, RingPhase.ringing);

        h.repo.invites = [_row(status: 'declined')];
        async.elapse(const Duration(seconds: 15));
        ring = h.container.read(incomingRingProvider(_call));
        expect(ring.phase, RingPhase.over, reason: 'boshqa qurilmada rad etildi');
        expect(h.repo.silentCall, everyElement(isTrue));
        expect(h.repo.silentInvited, everyElement(isTrue));
        h.dispose(async);
      });
    });

    test('GET call 404/405 stops rechecking; 401/5xx try again on the next tick', () {
      for (final (status, again) in [(404, false), (405, false), (401, true), (500, true)]) {
        fakeAsync((async) {
          final h = _Harness(async, setup: (r) => r.callReply = ApiError(status));
          h.container.listen(incomingRingProvider(_call), (_, _) {});
          async.flushMicrotasks();
          expect(h.repo.callCalls, 1);
          async.elapse(const Duration(seconds: 15));
          expect(h.repo.callCalls, again ? 2 : 1, reason: '$status');
          expect(h.container.read(incomingRingProvider(_call)).phase, RingPhase.ringing);
          h.dispose(async);
        });
      }
    });

    test('GET call shows the call over: the ring ends', () {
      fakeAsync((async) {
        final h = _Harness(async, setup: (r) => r.callReply = _info(status: 'ended'));
        h.container.listen(incomingRingProvider(_call), (_, _) {});
        async.flushMicrotasks();
        expect(h.container.read(incomingRingProvider(_call)).phase, RingPhase.over);
        h.dispose(async);
      });
    });

    test('when the watcher settles the ring (poll saw it answered elsewhere), the ring screen ends too', () {
      fakeAsync((async) {
        final h = _Harness(async);
        h.socket.emit(_ring());
        async.flushMicrotasks();
        final call = h.ringing!;
        h.container.listen(incomingRingProvider(call), (_, _) {});
        async.flushMicrotasks();
        expect(h.container.read(incomingRingProvider(call)).phase, RingPhase.ringing);

        h.repo.invites = [_row(status: 'joined')];
        async.elapse(const Duration(seconds: 15));
        expect(h.ringing, isNull);
        expect(h.container.read(incomingRingProvider(call)).phase, RingPhase.over);
        h.dispose(async);
      });
    });

    test('decline closes at once; the PATCH is best effort and silent on 403', () {
      fakeAsync((async) {
        final h = _Harness(async);
        h.socket.emit(_ring());
        async.flushMicrotasks();
        final call = h.ringing!;
        h.container.listen(incomingRingProvider(call), (_, _) {});
        async.flushMicrotasks();
        h.container.read(incomingRingProvider(call).notifier).decline();
        async.flushMicrotasks();
        expect(h.container.read(incomingRingProvider(call)).phase, RingPhase.declined);
        expect(h.ringing, isNull);
        expect(h.repo.silentDecline, [isTrue]);
        h.dispose(async);
      });
    });
  });
}
