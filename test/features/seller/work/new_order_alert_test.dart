import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:tezkor_himoya_app/core/calls/ringing_call.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/providers.dart';
import 'package:tezkor_himoya_app/core/realtime/user_socket.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/session/app_user.dart';
import 'package:tezkor_himoya_app/core/session/role_policy.dart';
import 'package:tezkor_himoya_app/core/session/seller_access.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/answer_controller.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/answer_queue.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/new_order_alert_controller.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/new_order_alert_state.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/new_order_cue.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/new_order_signal.dart';

import 'work_fakes.dart';

final _t0 = DateTime.utc(2026, 11, 21, 9);
const _min = Duration(minutes: 1);

class _Socket implements UserSocket {
  final frames = StreamController<Map<String, dynamic>>.broadcast(sync: true);
  final again = StreamController<void>.broadcast(sync: true);

  @override
  Stream<Map<String, dynamic>> get events => frames.stream;

  @override
  Stream<void> get reconnected => again.stream;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Session extends SessionController {
  _Session(this._initial);
  final SessionState _initial;

  @override
  SessionState build() => _initial;
}

/// Soxta navbat (bosh sahifa / "Yangi" ro'yxati) — test o'zi almashtiradi.
class _Queue extends Notifier<AnswerQueue> {
  @override
  AnswerQueue build() => const AnswerQueue(items: [], loading: true);

  void put(AnswerQueue q) => state = q;
}

final _queueProvider = NotifierProvider<_Queue, AnswerQueue>(_Queue.new);

class _Flag extends Notifier<bool> {
  @override
  bool build() => false;

  void put(bool v) => state = v;
}

final _heldProvider = NotifierProvider<_Flag, bool>(_Flag.new);
final _busyProvider = NotifierProvider<_Flag, bool>(_Flag.new);

class _Cue implements NewOrderCue {
  final played = <NewOrderCueKind>[];

  @override
  Future<void> play(NewOrderCueKind kind) async => played.add(kind);
}

SessionState _seller({String role = 'advokat', bool limited = false, bool accept = true, List<String>? hidden}) =>
    SessionState(
      status: AuthStatus.signedIn,
      user: AppUser.fromJson({'id': 'u-1', 'role': role, 'name': 'Dilshod Rahimov'}),
      policy: hidden == null
          ? const RolePolicyState.off()
          : RolePolicyState(PolicyStatus.ready, RolePolicy.fromJson({'hidden_page_ids': hidden})),
      seller: SellerAccess.fromJson({
        'account_status': 'active',
        'limited_access': limited,
        'available_actions': {'accept_orders': accept},
      }),
    );

Map<String, dynamic> _assigned(String id, {Duration due = const Duration(minutes: 30), String? service}) => {
  'event': 'marketplace.assignment_received',
  'order_id': id,
  'work_id': 'MP-$id',
  'service_title': service ?? 'Xizmat $id',
  'acceptance_deadline_at': _t0.add(due).toIso8601String(),
};

class _Rig {
  _Rig(this.async, {SessionState? session, Map<String, WorkRoute> routes = const {}}) {
    api = FakeWorkApi({...routes});
    c = ProviderContainer(
      overrides: [
        apiClientProvider.overrideWithValue(api),
        userSocketProvider.overrideWithValue(socket),
        sessionProvider.overrideWith(() => _Session(session ?? _seller())),
        answerQueueProvider.overrideWith((ref, _) => ref.watch(_queueProvider)),
        newOrderHeldProvider.overrideWith((ref) => ref.watch(_heldProvider)),
        newOrderCallBusyProvider.overrideWith((ref) => ref.watch(_busyProvider)),
        newOrderCueProvider.overrideWithValue(cue),
        newOrderAlertProvider.overrideWith(() => NewOrderAlertController(now: () => now)),
      ],
      retry: (_, _) => null,
    );
    c.listen(newOrderAlertProvider, (_, _) {});
    settle();
  }

  final FakeAsync async;
  final socket = _Socket();
  final cue = _Cue();
  late final FakeWorkApi api;
  late final ProviderContainer c;

  DateTime get now => _t0.add(async.elapsed);
  NewOrderAlertState get state => c.read(newOrderAlertProvider);
  NewOrderAlertController get ctl => c.read(newOrderAlertProvider.notifier);

  void settle([Duration d = Duration.zero]) {
    async.flushMicrotasks();
    async.elapse(d);
    async.flushMicrotasks();
  }

  void emit(Map<String, dynamic> ev) {
    socket.frames.add(ev);
    settle();
  }

  void queue(List<AnswerItem> items) {
    c.read(_queueProvider.notifier).put(AnswerQueue(items: items, at: now));
    settle();
  }

  void held(bool v) {
    c.read(_heldProvider.notifier).put(v);
    settle();
  }

  void busy(bool v) {
    c.read(_busyProvider.notifier).put(v);
    settle();
  }

  void dispose() {
    c.dispose();
    settle();
  }
}

AnswerItem _item(
  String id, {
  Duration due = const Duration(minutes: 30),
  AnswerSource source = AnswerSource.assignment,
  String client = 'Sardor Aliyev',
}) => AnswerItem(
  id: id,
  source: source,
  title: 'Xizmat $id',
  question: 'Savol $id',
  clientName: client,
  deadlineAt: _t0.add(due),
);

void main() {
  group('NewOrderSignal', () {
    test('to\'g\'ridan-to\'g\'ri hodisa va bildirishnoma ichidagisi bir xil o\'qiladi', () {
      final direct = NewOrderSignal.of(_assigned('o1', service: 'Ajrashish'))!;
      expect(direct.event, NewOrderEvent.assigned);
      expect(direct.name, 'marketplace.assignment_received');
      expect(direct.orderId, 'o1');
      expect(direct.workId, 'MP-o1');
      expect(direct.serviceTitle, 'Ajrashish');
      expect(direct.deadlineAt, _t0.add(_min * 30));

      final note = NewOrderSignal.of({
        'event': 'notification.created',
        'notification': {
          'id': 'n1',
          'body': '«Ajrashish» — 30 daqiqa ichida qabul qiling',
          'data': {'event': 'marketplace_assignment_received', 'order_id': 'o1', 'work_id': 'MP-o1'},
        },
      })!;
      expect(note.event, NewOrderEvent.assigned);
      expect(note.name, 'marketplace.assignment_received');
      expect(note.orderId, 'o1');
      expect(note.serviceTitle, isEmpty, reason: 'bildirishnoma matni xizmat nomi emas');

      // `data` ichida va `order` obyektida ham.
      final nested = NewOrderSignal.of({
        'event': 'marketplace.assignment_received',
        'data': {
          'order': {'id': 'o2', 'service_title': 'Meros', 'work_id': 'MP-2', 'acceptance_deadline_at': 1795000000},
          'seller_response_minutes': '15',
        },
      })!;
      expect(nested.orderId, 'o2');
      expect(nested.serviceTitle, 'Meros');
      expect(nested.workId, 'MP-2');
      expect(nested.deadlineAt, isNotNull);
      expect(nested.responseMinutes, 15);
    });

    test('turlar va yakun sabablari', () {
      NewOrderSignal sig(String name, [Map<String, dynamic> extra = const {}]) =>
          NewOrderSignal.of({'event': name, 'order_id': 'o1', ...extra})!;
      final soon = sig('marketplace.assignment_deadline_soon', {'minutes_left': 5});
      expect(soon.event, NewOrderEvent.reminder);
      expect(soon.minutesLeft, 5);
      expect(sig('marketplace.reassignment_started').event, NewOrderEvent.reassigned);
      expect(sig('marketplace.reassignment_accepted').cause, NewOrderCause.reassigned);
      expect(sig('marketplace.reassignment_expired').event, NewOrderEvent.settled);
      expect(sig('marketplace.assignment_escalated').cause, NewOrderCause.expired);
      expect(sig('marketplace.assignment_escalation_resolved').cause, NewOrderCause.expired);
      expect(sig('marketplace.assignment_expired').cause, NewOrderCause.expired);
      expect(sig('marketplace.order_accepted').cause, NewOrderCause.accepted);
      expect(sig('marketplace.purchase_rejected').cause, NewOrderCause.cancelled);
      expect(sig('marketplace.order_cancelled').cause, NewOrderCause.cancelled);
      expect(sig('marketplace.checklist_updated').event, NewOrderEvent.refresh);
      expect(sig('marketplace.cancellation_review_created').event, NewOrderEvent.refresh);

      final urgent = NewOrderSignal.of({'event': 'urgent_advokat.group_assigned', 'record_id': 'r1'})!;
      expect(urgent.event, NewOrderEvent.urgent);
      expect(urgent.recordId, 'r1');
      expect(
        NewOrderSignal.of({'event': 'urgent_advokat.transferred', 'record_id': 'r2'})!.event,
        NewOrderEvent.urgent,
      );
      expect(NewOrderSignal.of({'event': 'urgent_advokat.meeting_created', 'record_id': 'r3'}), isNull);
      expect(NewOrderSignal.of({'event': 'document_request.pool_created'})!.event, NewOrderEvent.document);
      expect(NewOrderSignal.of({'event': 'secure_chat.message_created'}), isNull);
      expect(NewOrderSignal.of({'event': 'notification.created', 'notification': <String, dynamic>{}}), isNull);
      expect(NewOrderSignal.of(const {}), isNull);
    });

    // 2026-11-21 (MOBILE §3, §8; PART2 "Orders"): qaytarib olish, qabulda
    // xizmat chati, eslatmada `minutes_left` (eski `remaining_minutes` ham).
    test('assignment_revoked (nuqtali va pastki chiziqli), service_chat_opened, remaining_minutes', () {
      final direct = NewOrderSignal.of({
        'event': 'marketplace.assignment_revoked',
        'order_id': 'o1',
        'reason': 'reassigned',
        'revoked_at': '2026-11-21T09:05:00Z',
      })!;
      expect((direct.event, direct.cause), (NewOrderEvent.settled, NewOrderCause.reassigned));
      expect(direct.revoked, isTrue);
      expect(direct.reason, 'reassigned');
      expect(direct.revokedAt, DateTime.utc(2026, 11, 21, 9, 5));

      final note = NewOrderSignal.of({
        'event': 'notification.created',
        'notification': {
          'id': 'n1',
          'data': {'event': 'marketplace_assignment_revoked', 'order_id': 'o1', 'reason': 'reassigned'},
        },
      })!;
      expect(note.name, 'marketplace.assignment_revoked');
      expect(note.revoked, isTrue);
      expect(note.orderId, 'o1');

      // Bildirishnomada `data.event` bo'lmasa — qatorning o'z turi (faqat marketplace).
      final typed = NewOrderSignal.of({
        'event': 'notification.created',
        'notification': {
          'type': 'marketplace.assignment_revoked',
          'data': {'order_id': 'o1'},
        },
      })!;
      expect(typed.revoked, isTrue);
      expect(
        NewOrderSignal.of({
          'event': 'notification.created',
          'notification': {
            'type': 'in_app',
            'data': {'order_id': 'o1'},
          },
        }),
        isNull,
      );

      final raw = NewOrderSignal.of({'event': 'marketplace_assignment_revoked', 'order_id': 'o1'})!;
      expect(raw.revoked, isTrue);

      final opened = NewOrderSignal.of({'event': 'marketplace.service_chat_opened', 'order_id': 'o1'})!;
      expect((opened.event, opened.cause, opened.revoked), (NewOrderEvent.settled, NewOrderCause.accepted, false));

      final old = NewOrderSignal.of({
        'event': 'marketplace.assignment_deadline_soon',
        'order_id': 'o1',
        'remaining_minutes': 7,
      })!;
      expect(old.minutesLeft, 7);
      final both = NewOrderSignal.of({
        'event': 'marketplace.assignment_deadline_soon',
        'order_id': 'o1',
        'minutes_left': 4,
        'remaining_minutes': 7,
      })!;
      expect(both.minutesLeft, 4, reason: 'minutes_left avval');
      expect(direct.minutesLeft, isNull);
      expect(NewOrderSignal.of(_assigned('o1'))!.revoked, isFalse);
    });
  });

  group('NewOrderAlertController', () {
    test('yangi buyurtma: oyna, bitta signal; yopilgach o\'sha muddatga qayta chiqmaydi, yangisiga — chiqadi', () {
      fakeAsync((async) {
        final r = _Rig(async)..queue(const []);
        r.emit(_assigned('a', service: 'Ajrashish'));
        final s = r.state;
        expect(s.current?.id, 'a');
        expect(s.view, NewOrderView.sheet);
        expect(s.current!.reason, NewOrderReason.arrived);
        expect(s.current!.item.title, 'Ajrashish');
        expect(s.current!.item.cabinet?.workId, 'MP-a');
        expect(s.current!.item.deadlineAt, _t0.add(_min * 30));
        expect(r.cue.played, isEmpty, reason: 'signal — oyna haqiqatan ko\'ringanda');

        r.ctl.shown('a');
        r.ctl.shown('a');
        expect(r.cue.played, [NewOrderCueKind.arrived], reason: 'bir marta');

        r.ctl.closed('a');
        expect(r.state.current, isNull);
        r.settle(const Duration(seconds: 25));
        r.emit(_assigned('a'));
        expect(r.state.current, isNull, reason: 'o\'sha biriktirish — yopilgan');

        r.settle(const Duration(seconds: 25));
        r.emit(_assigned('a', due: _min * 50));
        expect(r.state.current?.id, 'a', reason: 'yangi muddat — yangi biriktirish');
        r.dispose();
      });
    });

    test('socket va bildirishnoma birga kelsa — bitta ogohlantirish, bitta signal', () {
      fakeAsync((async) {
        final r = _Rig(async)..queue(const []);
        r.emit(_assigned('a'));
        r.emit({
          'event': 'notification.created',
          'notification': {
            'data': {'event': 'marketplace_assignment_received', 'order_id': 'a'},
          },
        });
        expect(r.state.current?.id, 'a');
        expect(r.state.others, 0);
        r.ctl.shown('a');
        expect(r.cue.played, hasLength(1));
        r.dispose();
      });
    });

    test(
      'ilova ochilgandagi ro\'yxat — ogohlantirishsiz; hodisa yoki qayta ulanishdan keyin paydo bo\'lgani — oyna',
      () {
        fakeAsync((async) {
          final r = _Rig(async);
          expect(r.state.current, isNull, reason: 'navbat hali yuklanmoqda');
          r.queue([_item('a')]);
          expect(r.state.current, isNull, reason: 'birinchi ro\'yxat — bosh sahifa kartasi ko\'rsatadi');

          // Hodisasiz paydo bo'lgan (sahifalash, xatodan tiklanish) — "yangi" emas.
          r.queue([_item('a'), _item('b')]);
          expect(r.state.current, isNull);

          // Marketplace hodisasidan keyin paydo bo'lgan (taklif, qayta biriktirish).
          r.emit({'event': 'marketplace.reassignment_started', 'order_id': 'c'});
          r.queue([_item('a'), _item('b'), _item('c', due: _min * 20, source: AnswerSource.offer)]);
          expect(r.state.current?.id, 'c');
          expect(r.state.current!.item.source, AnswerSource.offer);
          expect(r.state.current!.item.clientName, 'Sardor Aliyev');
          expect(r.state.others, 2);

          // Oyna kutayotgan paytda hodisa ta'siri tugadi — keyingi paydo bo'lgani yangi emas.
          r.settle(const Duration(seconds: 16));
          r.queue([_item('a'), _item('b'), _item('c', due: _min * 20, source: AnswerSource.offer), _item('d')]);
          r.ctl.closed('c');
          expect(r.state.current, isNull);

          // Qayta ulanish ham "yangi" oynasini ochadi.
          r.socket.again.add(null);
          r.queue([_item('a'), _item('b'), _item('d'), _item('e', due: _min * 25)]);
          expect(r.state.current?.id, 'e');
          r.dispose();
        });
      },
    );

    test('ilova qulfi va kirish animatsiyasi — kutadi, ochilgach ko\'rsatadi', () {
      fakeAsync((async) {
        final r = _Rig(async)..queue(const []);
        r.held(true);
        r.emit(_assigned('a'));
        expect(r.state.current, isNull);
        r.held(false);
        expect(r.state.current?.id, 'a');
        r.dispose();
      });
    });

    test('faol qo\'ng\'iroq: ovozsiz banner, bosilsa — oyna (ovozsiz); qo\'ng\'iroq tugasa — oyna va signal', () {
      fakeAsync((async) {
        final r = _Rig(async)..queue(const []);
        r.busy(true);
        r.emit(_assigned('a'));
        expect(r.state.current?.id, 'a');
        expect(r.state.view, NewOrderView.banner);
        r.ctl.shown('a');
        expect(r.cue.played, isEmpty);
        r.ctl.expand('a');
        expect(r.state.view, NewOrderView.sheet);
        r.ctl.shown('a');
        expect(r.cue.played, isEmpty, reason: 'qo\'ng\'iroq paytida ovoz yo\'q');
        r.ctl.closed('a');

        r.emit(_assigned('b'));
        expect(r.state.view, NewOrderView.banner);
        r.ctl.shown('b');
        r.busy(false);
        expect(r.state.current?.id, 'b');
        expect(r.state.view, NewOrderView.sheet);
        r.ctl.shown('b');
        expect(r.cue.played, [NewOrderCueKind.arrived]);
        r.dispose();
      });
    });

    test('kiruvchi qo\'ng\'iroq jiringlayapti — kutadi va jim; rad etilsa — oyna va signal, qabul qilinsa — ovozsiz banner', () {
      fakeAsync((async) {
        final r = _Rig(async)..queue(const []);
        void ring(String? id) {
          r.c.read(ringingCallIdProvider.notifier).set(id);
          r.settle();
        }

        ring('call-1');
        r.emit(_assigned('a'));
        r.emit({'event': 'urgent_advokat.group_assigned', 'record_id': 'r1'});
        expect(r.state.current, isNull, reason: 'oyna qo\'ng\'iroq banneri ostida ochilmaydi');
        expect(r.state.notice, isNull);
        expect(r.cue.played, isEmpty, reason: 'jiringlash ustiga ohang chalinmaydi');
        // Rad etildi yoki javobsiz qoldi — jiringlash tugadi: oyna, keyin signal.
        ring(null);
        expect(r.state.current?.id, 'a');
        expect(r.state.view, NewOrderView.sheet);
        expect(r.state.notice?.kind, NewWorkKind.urgent);
        r.ctl.shown('a');
        expect(r.cue.played, [NewOrderCueKind.arrived]);
        r.ctl.closed('a');
        r.ctl.clearNotice();
        r.settle(NewOrderAlertController.cueGap + const Duration(seconds: 1));

        // Qabul qilindi: jiringlash tugaydi va qo'ng'iroq boshlanadi — ovozsiz banner.
        ring('call-2');
        r.emit(_assigned('b'));
        expect(r.state.current, isNull);
        r.c.read(ringingCallIdProvider.notifier).set(null);
        r.busy(true);
        expect(r.state.current?.id, 'b');
        expect(r.state.view, NewOrderView.banner);
        r.ctl.shown('b');
        expect(r.cue.played, [NewOrderCueKind.arrived], reason: 'qo\'ng\'iroq paytida ovoz yo\'q');
        r.dispose();
      });
    });

    test('host ko\'rgan qo\'ng\'iroq sahifasi (provayder ulanmagan bo\'lsa ham) — banner va ovozsiz', () {
      fakeAsync((async) {
        final r = _Rig(async)..queue(const []);
        r.ctl.setCallScreen(true);
        r.emit(_assigned('a'));
        expect(r.state.view, NewOrderView.banner);
        r.ctl.shown('a');
        expect(r.cue.played, isEmpty);
        r.ctl.setCallScreen(false);
        expect(r.state.view, NewOrderView.sheet);
        r.ctl.shown('a');
        expect(r.cue.played, [NewOrderCueKind.arrived]);
        // Provayder va host birga: ikkalasidan biri band bo'lsa — banner.
        r.busy(true);
        r.ctl.setCallScreen(true);
        r.busy(false);
        r.emit(_assigned('b'));
        r.ctl.closed('a');
        expect(r.state.current?.id, 'b');
        expect(r.state.view, NewOrderView.banner);
        r.dispose();
      });
    });

    test('eslatma: yopilgan buyurtma "N daqiqa qoldi" bilan qayta ochiladi; ko\'rinib turganda — eslatma signali', () {
      fakeAsync((async) {
        final r = _Rig(async)..queue(const []);
        r.emit(_assigned('a', due: _min * 10));
        r.ctl.shown('a');
        r.ctl.closed('a');
        r.settle(const Duration(seconds: 30));
        r.emit({'event': 'marketplace.assignment_deadline_soon', 'order_id': 'a', 'minutes_left': 5});
        final s = r.state;
        expect(s.current?.id, 'a');
        expect(s.current!.reason, NewOrderReason.reminder);
        expect(s.current!.minutesLeft, 5);
        r.ctl.shown('a');
        expect(r.cue.played, [NewOrderCueKind.arrived, NewOrderCueKind.reminder]);

        // Ko'rinib turgan oynaga eslatma — sababi yangilanadi va signal chalinadi.
        r.settle(const Duration(seconds: 30));
        r.emit({'event': 'marketplace.assignment_deadline_soon', 'order_id': 'a', 'minutes_left': 2});
        expect(r.state.current!.minutesLeft, 2);
        expect(r.cue.played.last, NewOrderCueKind.reminder);
        expect(r.cue.played, hasLength(3));
        r.dispose();
      });
    });

    test('ketma-ket kelgan buyurtmalar — muddati yaqini birinchi, signal 10 soniyada bittadan ko\'p emas', () {
      fakeAsync((async) {
        final r = _Rig(async)..queue(const []);
        r.emit(_assigned('late', due: _min * 30));
        r.emit(_assigned('soon', due: _min * 12));
        expect(r.state.current?.id, 'soon');
        expect(r.state.others, 1);
        r.ctl.shown('soon');
        r.ctl.closed('soon');
        expect(r.state.current?.id, 'late');
        r.ctl.shown('late');
        expect(r.cue.played, hasLength(1), reason: 'ikkinchisi darhol — ovozsiz');
        r.dispose();
      });
    });

    test('shu ilovada (boshqa kartadan) javob berilgani navbatdan chiqadi', () {
      fakeAsync((async) {
        final r = _Rig(async, routes: {'POST /orders/b/accept': (_, _) => const <String, dynamic>{}})..queue(const []);
        r.emit(_assigned('a', due: _min * 20));
        r.emit(_assigned('b', due: _min * 25));
        expect(r.state.current?.id, 'a');
        unawaited(r.c.read(answerProvider.notifier).accept('b', deadline: _t0.add(_min * 25)));
        r.settle();
        expect(r.state.others, 0, reason: '"b" ga javob berildi');
        r.ctl.closed('a');
        expect(r.state.current, isNull);
        r.dispose();
      });
    });

    test('boshqa joyda hal bo\'ldi: ko\'rinib turgani — "gone", ko\'rinmagani — jim tashlanadi', () {
      fakeAsync((async) {
        final r = _Rig(async)..queue(const []);
        r.emit(_assigned('a'));
        r.queue([_item('a')]);
        expect(r.state.current!.confirmed, isTrue);
        expect(r.state.current!.item.question, 'Savol a', reason: 'navbatdagi to\'liq ma\'lumot');
        r.ctl.shown('a');
        r.queue(const []);
        expect(r.state.current?.id, 'a');
        expect(r.state.gone, isTrue);
        r.ctl.closed('a');
        expect(r.state.current, isNull);

        r.settle(const Duration(seconds: 25));
        r.emit(_assigned('b'));
        r.queue([_item('b')]);
        r.queue(const []);
        expect(r.state.current, isNull);
        r.dispose();
      });
    });

    test('qaytarib olindi: ko\'rinib turgan oyna — sababi bilan, ~3 s dan keyin yopiladi; navbatdagisi — olinadi', () {
      fakeAsync((async) {
        final r = _Rig(async)..queue(const []);
        r.emit(_assigned('a', due: _min * 20));
        r.emit(_assigned('b', due: _min * 25));
        r.ctl.shown('a');
        expect(r.state.others, 1);
        r.emit({'event': 'marketplace.assignment_revoked', 'order_id': 'b', 'reason': 'reassigned'});
        expect(r.state.current?.id, 'a');
        expect(r.state.others, 0, reason: 'navbatdagi "b" olib tashlandi');
        expect(r.state.gone, isFalse);
        expect(r.c.read(answerProvider).isRevoked('b'), isTrue);

        r.emit({'event': 'marketplace.assignment_revoked', 'order_id': 'a', 'reason': 'reassigned'});
        expect(r.state.current?.id, 'a', reason: 'ko\'rinib turgan oyna sababni ko\'rsatadi');
        expect(r.state.gone, isTrue);
        expect(r.state.goneCause, NewOrderCause.reassigned);
        expect(r.state.revoked, isTrue);
        // Oyna o'zi yopadi; yopmasa — zaxira taymer.
        r.settle(newOrderRevokedFor + const Duration(seconds: 3));
        expect(r.state.current, isNull);

        // Yana shu advokatga biriktirildi (yangi muddat) — belgi olinadi, oyna chiqadi.
        r.settle(const Duration(seconds: 25));
        r.emit(_assigned('a', due: _min * 40));
        expect(r.c.read(answerProvider).isRevoked('a'), isFalse);
        expect(r.state.current?.id, 'a');
        expect(r.state.gone, isFalse);
        r.dispose();
      });
    });

    test('qaytarib olindi: qo\'ng\'iroq paytidagi banner darhol yo\'qoladi; belgini orol qo\'ygan bo\'lsa ham', () {
      fakeAsync((async) {
        final r = _Rig(async)..queue(const []);
        r.busy(true);
        r.emit(_assigned('a'));
        expect(r.state.view, NewOrderView.banner);
        r.ctl.shown('a');
        r.emit({'event': 'marketplace.assignment_revoked', 'order_id': 'a'});
        expect(r.state.current, isNull, reason: 'bannerda sabab ko\'rsatilmaydi — olinadi');
        r.busy(false);

        // Belgini javob muddati oroli qo'ygan (bu kontroller hodisani hali ko'rmagan).
        r.emit(_assigned('c'));
        r.ctl.shown('c');
        r.c.read(answerProvider.notifier).revoke('c');
        r.settle();
        expect(r.state.current?.id, 'c');
        expect(r.state.revoked, isTrue);
        r.ctl.closed('c');
        expect(r.state.current, isNull);
        // Qaytarib olingan buyurtma uchun eslatma — chiqmaydi.
        r.emit({'event': 'marketplace.assignment_deadline_soon', 'order_id': 'c', 'minutes_left': 5});
        expect(r.state.current, isNull);
        r.dispose();
      });
    });

    test('o\'sha buyurtma sahifasi ochiq — skip: ovozsiz yopiladi', () {
      fakeAsync((async) {
        final r = _Rig(async)..queue(const []);
        r.emit(_assigned('a'));
        r.ctl.skip('a');
        expect(r.state.current, isNull);
        expect(r.cue.played, isEmpty);
        r.dispose();
      });
    });

    test('muddati o\'tgan yoki muddatsiz payload\'li eski buyurtma — ogohlantirishsiz', () {
      fakeAsync((async) {
        final r = _Rig(async)..queue(const []);
        r.emit(_assigned('a', due: -_min));
        expect(r.state.current, isNull);
        r.dispose();
      });
    });

    test('Tezkor so\'rov va hujjat so\'rovi — engil xabar (8 s), rol siyosati yopgan bo\'lsa — yo\'q', () {
      fakeAsync((async) {
        final r = _Rig(async)..queue(const []);
        r.emit({'event': 'urgent_advokat.group_assigned', 'record_id': 'r1'});
        final n = r.state.notice!;
        expect(n.kind, NewWorkKind.urgent);
        expect(n.route, Routes.sellerUrgent('r1'));
        expect(r.cue.played, [NewOrderCueKind.notice]);
        r.settle(const Duration(seconds: 9));
        expect(r.state.notice, isNull);

        r.emit({'event': 'document_request.pool_created'});
        expect(r.state.notice?.kind, NewWorkKind.document);
        expect(r.state.notice?.route, Routes.sellerDocumentsList);
        r.ctl.clearNotice();
        expect(r.state.notice, isNull);
        r.dispose();
      });
      fakeAsync((async) {
        final r = _Rig(async, session: _seller(hidden: [PageIds.urgentJobs, PageIds.lawyerDocumentRequests]))
          ..queue(const []);
        r.emit({'event': 'urgent_advokat.group_assigned', 'record_id': 'r1'});
        r.emit({'event': 'document_request.pool_created'});
        expect(r.state.notice, isNull);
        expect(r.cue.played, isEmpty);
        r.dispose();
      });
    });

    test('mijoz, tasdiqlanmagan va qabul yopiq advokat — hech narsa', () {
      for (final session in [
        SessionState(status: AuthStatus.signedIn, user: AppUser.fromJson(const {'id': 'c-1', 'role': 'client'})),
        _seller(limited: true),
        _seller(accept: false),
        const SessionState(status: AuthStatus.signedOut),
      ]) {
        fakeAsync((async) {
          final r = _Rig(async, session: session)..queue([_item('x')]);
          r.emit(_assigned('a'));
          r.emit({'event': 'urgent_advokat.group_assigned', 'record_id': 'r1'});
          expect(r.state, NewOrderAlertState.idle);
          expect(r.cue.played, isEmpty);
          r.dispose();
        });
      }
    });

    test('xato javob (masalan, 500) ogohlantirishni buzmaydi: natija bo\'lmasa navbatda qoladi', () {
      fakeAsync((async) {
        final r = _Rig(async, routes: {'POST /orders/a/accept': (_, _) => throw ApiError(500)})..queue(const []);
        r.emit(_assigned('a'));
        Object? error;
        unawaited(
          r.c.read(answerProvider.notifier).accept('a').catchError((Object e) {
            error = e;
            return AnswerOutcome.accepted;
          }),
        );
        r.settle();
        expect(error, isA<ApiError>());
        expect(r.state.current?.id, 'a');
        r.dispose();
      });
    });
  });
}
