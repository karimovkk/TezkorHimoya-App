import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/live_activity/live_activity_service.dart';
import 'package:tezkor_himoya_app/core/live_activity/live_content.dart';
import 'package:tezkor_himoya_app/core/live_activity/live_route.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/network/json_read.dart';
import 'package:tezkor_himoya_app/core/network/ws_client.dart';
import 'package:tezkor_himoya_app/core/providers.dart';
import 'package:tezkor_himoya_app/core/realtime/user_socket.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/session/app_user.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/features/orders/data/models/market_order.dart';
import 'package:tezkor_himoya_app/features/orders/logic/order_detail_controller.dart';
import 'package:tezkor_himoya_app/features/orders/logic/order_live_activity.dart';
import 'package:tezkor_himoya_app/features/orders/logic/order_live_content.dart';

import '../../helpers/fake_live_activity.dart';
import '../../helpers/real_timers.dart';
import 'order_test_app.dart';

final l = lookupAppLocalizations(const Locale('uz'));

/// Sinov soati (UTC): hamma muddatlar shunga nisbatan.
final _t0 = DateTime.utc(2026, 11, 21, 10);

const _service = 'Mehnat shartnomasini tekshirish';
const _lawyer = 'Dilnoza Rahimova';
const _k1 = 'order:o1';

String _iso(DateTime d) => d.toUtc().toIso8601String();

/// `GET /marketplace/me/orders` qatori (production shakli; mijoz izohida
/// telefon — ekran qulfiga chiqmasligi tekshiriladi).
Map<String, dynamic> _row(
  String id, {
  String status = 'paid',
  String settlement = 'paid',
  String? assignment,
  DateTime? deadline,
  num? minutes,
  bool lawyer = false,
  String? room,
  DateTime? started,
  DateTime? due,
  Map<String, dynamic>? rating,
  Map<String, dynamic>? resolution,
  String title = _service,
}) => {
  'id': id,
  'work_id': 'MP-$id',
  'status': status,
  'payment_status': settlement,
  'service_title': title,
  'price': 250000,
  'details': {
    'client_note': 'Ishdan bo\'shatishdi, raqamim +998901234567',
    'assignment_status': ?assignment,
    if (deadline != null) 'acceptance_deadline_at': _iso(deadline),
    'seller_response_minutes': ?minutes,
  },
  if (lawyer) 'lawyer': {'id': 'u-l', 'name': _lawyer, 'phone': '+998907654321'},
  if (room != null) ...{'secure_chat_room_id': room, 'can_start_chat': true},
  if (started != null) 'started_at': _iso(started),
  if (due != null) 'expected_completed_at': _iso(due),
  'rating': ?rating,
  'resolution': ?resolution,
};

/// To'langan, mutaxassis javobi kutilmoqda.
Map<String, dynamic> _awaiting(String id, {Duration left = const Duration(minutes: 25), num? minutes = 30}) =>
    _row(id, assignment: 'waiting_seller_acceptance', deadline: _t0.add(left), minutes: minutes);

/// Mutaxassis qabul qildi (ish hali boshlanmagan), chat ochiq.
Map<String, dynamic> _accepted(String id, {bool chat = true}) =>
    _row(id, status: 'accepted', assignment: 'accepted', lawyer: true, room: chat ? 'room-$id' : null);

/// Ish jarayonda; [due] — topshirish muddati.
Map<String, dynamic> _working(String id, {Duration due = const Duration(hours: 3)}) => _row(
  id,
  status: 'in_progress',
  lawyer: true,
  room: 'room-$id',
  started: _t0.subtract(const Duration(hours: 1)),
  due: _t0.add(due),
);

/// Yakunlangan, baholash oynasi ochiq ([until] gacha).
Map<String, dynamic> _completed(String id, {Duration until = const Duration(minutes: 12)}) => _row(
  id,
  status: 'completed',
  lawyer: true,
  room: 'room-$id',
  rating: {'available': true, 'deadline_at': _iso(_t0.add(until))},
);

/// Mutaxassis qabul qila olmadi — mijoz davomini tanlaydi.
Map<String, dynamic> _choose(String id, {Duration left = const Duration(minutes: 20)}) => _row(
  id,
  status: 'resolution_required',
  resolution: {
    'can_choose': true,
    'offer': {
      'id': 'of-$id',
      'status': 'pending_client_choice',
      'options': ['reassign', 'refund'],
      'deadline_at': _iso(_t0.add(left)),
    },
  },
);

MarketOrder _order(Map<String, dynamic> row) => MarketOrder.fromJson(row);

OrderLiveView? _view(Map<String, dynamic> row, {DateTime? now, AppLocalizations? loc}) =>
    orderLiveView(loc ?? l, _order(row), now: now ?? _t0);

/// `/ws/users/me` o'rniga: test hodisalarni o'zi yuboradi.
class _Socket implements UserSocket {
  @override
  void setForeground(bool foreground) {}

  final _events = StreamController<Map<String, dynamic>>.broadcast();
  final _reconnects = StreamController<void>.broadcast();

  void emit(Map<String, dynamic> e) => _events.add(e);
  void reconnect() => _reconnects.add(null);

  bool get listening => _events.hasListener;

  @override
  Stream<Map<String, dynamic>> get events => _events.stream;
  @override
  Stream<Map<String, dynamic>> on(String prefix) => events.where((m) => str(m['event']).startsWith(prefix));
  @override
  Stream<void> get reconnected => _reconnects.stream;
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
  Future<void> dispose() async {}
}

/// Soxta Live Activity xizmati: `staleAt`, ustunlik, yopish muddati va qayta
/// yaratilgan sarlavhalar ham yoziladi; [on] false — qurilmada Live Activity
/// yo'q (Android, sozlamada o'chiq).
class _Live extends FakeLiveActivityService {
  final staleAts = <String, DateTime?>{};
  final relevances = <String, double>{};
  final dismissed = <String, Duration>{};

  /// Har yangi ochilishdagi sarlavha (qayta yaratilgani ham).
  final created = <String, LiveHeader>{};
  bool on = true;

  @override
  Future<bool> supported() async => on;

  @override
  Future<bool> show(
    LiveHeader header,
    LiveContent content, {
    LiveAlert? alert,
    DateTime? staleAt,
    double relevance = 0,
  }) async {
    final k = FakeLiveActivityService.key(header.kind, header.refId);
    final fresh = !open.containsKey(k);
    final ok = await super.show(header, content, alert: alert, staleAt: staleAt, relevance: relevance);
    if (ok) {
      staleAts[k] = staleAt;
      relevances[k] = relevance;
      if (fresh) created[k] = header;
    }
    return ok;
  }

  @override
  Future<bool> update(
    LiveKind kind,
    String refId,
    LiveContent content, {
    LiveAlert? alert,
    DateTime? staleAt,
    double relevance = 0,
  }) async {
    final ok = await super.update(kind, refId, content, alert: alert, staleAt: staleAt, relevance: relevance);
    if (ok) {
      staleAts[FakeLiveActivityService.key(kind, refId)] = staleAt;
      relevances[FakeLiveActivityService.key(kind, refId)] = relevance;
    }
    return ok;
  }

  @override
  Future<void> end(LiveKind kind, String refId, {LiveContent? last, Duration dismissAfter = Duration.zero}) {
    dismissed[FakeLiveActivityService.key(kind, refId)] = dismissAfter;
    return super.end(kind, refId, last: last, dismissAfter: dismissAfter);
  }
}

/// iOS'dagi kabi: Live Activity bor ([LiveActivityService.enabled]).
class _IosLive extends _Live {
  @override
  bool get enabled => true;
}

class _Session extends SessionController {
  _Session(this.initial);

  final SessionState initial;

  @override
  SessionState build() => initial;

  void become(SessionState s) => state = s;
}

/// Til: o'zbekcha, testda almashtiriladi (`Prefs` siz).
class _Lang extends LocaleController {
  @override
  Locale build() => const Locale('uz');

  void use(Locale locale) => state = locale;
}

/// Soat va ilova ko'rinishi (old fon).
class _Clock {
  DateTime now = _t0;
  bool foreground = true;
}

SessionState _signedIn(String role) =>
    SessionState(status: AuthStatus.signedIn, user: AppUser.fromJson({'id': 'u-$role', 'role': role, 'name': 'Aziz'}));

class _Env {
  _Env({String role = 'client', _Live? live}) : live = live ?? _Live() {
    api = FakeOrdersApi({'GET /marketplace/me/orders': (_, _) => listAnswer()});
    c = ProviderContainer(
      retry: (_, _) => null,
      overrides: [
        apiClientProvider.overrideWithValue(api),
        liveActivityProvider.overrideWithValue(this.live),
        userSocketProvider.overrideWithValue(socket),
        sessionProvider.overrideWith(() => _Session(_signedIn(role))),
        localeProvider.overrideWith(_Lang.new),
        orderLiveActivityProvider.overrideWith(
          () => OrderLiveActivity(now: () => clock.now, foreground: () => clock.foreground),
        ),
      ],
    );
    addTearDown(c.dispose);
    tracker = c.read(orderLiveActivityProvider.notifier);
  }

  final _Live live;
  final socket = _Socket();
  final clock = _Clock();
  late final FakeOrdersApi api;
  late final ProviderContainer c;
  late final OrderLiveActivity tracker;

  /// Ro'yxat qatorlari; [listError] — ro'yxat xatosi (tarmoq).
  List<Map<String, dynamic>> rows = [];
  ApiError? listError;

  Object? listAnswer() {
    final e = listError;
    if (e != null) throw e;
    return {'items': rows, 'count': rows.length};
  }

  int get listCalls => api.count('GET /marketplace/me/orders');

  LiveContent? shown(String id) => live.contentOf(LiveKind.order, id);

  String? get state => c.read(orderLiveActivityProvider);
}

/// Debounce (600 ms) va so'rovlar tugashini kutadi — jarayon sekinlashganda ham
/// ([waitTimers]).
Future<void> _settle([int ms = 700]) => waitTimers(Duration(milliseconds: ms));

void main() {
  group('orderLiveView', () {
    test(
      'awaiting: ring over the seller_response_minutes window up to acceptance_deadline_at, stale at the deadline',
      () {
        final v = _view(_awaiting('o1', minutes: 20))!;
        final deadline = _t0.add(const Duration(minutes: 25));
        final c = v.content;
        expect(c.phase, OrderLivePhase.awaiting);
        expect(c.title, l.orderLiveAwaiting);
        expect(c.subtitle, _service);
        expect(c.startedAt, deadline.subtract(const Duration(minutes: 20)));
        expect(c.endsAt, deadline);
        expect(c.timerLabel, l.orderLiveLeft);
        expect(c.step, OrderLive.stepAccept);
        expect(v.staleAt, deadline);
        expect(v.opens, isTrue);
        expect(v.priority, OrderLive.priorityAwaiting);
        expect(v.actions, isEmpty);
        expect(v.changesAt, deadline);
      },
    );

    test('awaiting without seller_response_minutes: the 30-minute window', () {
      final c = _view(_awaiting('o1', minutes: null))!.content;
      expect(c.endsAt!.difference(c.startedAt!), const Duration(minutes: 30));
    });

    test('awaiting after the deadline: "another specialist is being chosen", no timer, no new island', () {
      final v = _view(_awaiting('o1'), now: _t0.add(const Duration(minutes: 26)))!;
      expect(v.content.title, l.orderLiveReassigning);
      expect(v.content.endsAt, isNull);
      expect(v.content.timerLabel, '');
      expect(v.staleAt, _t0.add(const Duration(minutes: 25)));
      expect(v.opens, isFalse);
    });

    test('accepted: who and "starting", the open-chat button with an allowed Live Activity route', () {
      final v = _view(_accepted('o1'))!;
      expect(v.content.phase, OrderLivePhase.accepted);
      expect(v.content.title, l.orderLiveAccepted);
      expect(v.content.subtitle, l.orderLiveStartingWith(_lawyer));
      expect(v.content.person, _lawyer);
      expect(v.content.step, OrderLive.stepWork);
      expect(v.opens, isFalse);
      final a = v.actions.single;
      expect(a.label, l.orderLiveOpenChat);
      expect(isLiveRoute(a.route), isTrue);
      expect(a.route, isLiveRoute(Routes.clientChat('room-o1')) ? Routes.clientChat('room-o1') : Routes.order('o1'));
      // Chat hali yopiq — tugma yo'q.
      expect(_view(_accepted('o1', chat: false))!.actions, isEmpty);
    });

    test('working: the delivery countdown only within 8 hours; paused work has none', () {
      final soon = _view(_working('o1'))!;
      expect(soon.content.phase, OrderLivePhase.working);
      expect(soon.content.title, l.orderLiveWorking);
      expect(soon.content.endsAt, _t0.add(const Duration(hours: 3)));
      expect(soon.content.timerLabel, l.orderLiveDueLeft);
      expect(soon.content.person, _lawyer);
      expect(soon.opens, isTrue);
      expect(soon.actions.single.label, l.orderLiveOpenChat);

      final later = _view(_working('o1', due: const Duration(hours: 20)))!;
      expect(later.content.endsAt, isNull);
      expect(later.content.timerLabel, '');
      expect(later.opens, isFalse);
      // Sanoq muddatga 8 soat qolganda boshlanadi — shunda qayta tekshiriladi.
      expect(later.changesAt, _t0.add(const Duration(hours: 12)));

      final overdue = _view(_working('o1'), now: _t0.add(const Duration(hours: 4)))!;
      expect(overdue.content.endsAt, isNull);
      expect(overdue.opens, isFalse);

      final paused = _view({
        ..._working('o1'),
        'additional_payment_request': {'id': 'ap1', 'status': 'pending', 'amount': 50000},
      })!;
      expect(paused.content.title, l.orderLivePaused);
      expect(paused.content.endsAt, isNull);
      expect(paused.opens, isFalse);
    });

    test('choose: resolution.offer.deadline_at countdown, the most important; after the deadline — the operator', () {
      final v = _view(_choose('o1'))!;
      expect(v.content.phase, OrderLivePhase.choose);
      expect(v.content.title, l.orderLiveChoose);
      expect(v.content.subtitle, l.orderLiveChooseHint);
      expect(v.content.endsAt, _t0.add(const Duration(minutes: 20)));
      expect(v.content.startedAt, _t0.add(const Duration(minutes: -10)));
      expect(v.opens, isTrue);
      expect(v.priority, OrderLive.priorityChoose);

      final over = _view(_choose('o1'), now: _t0.add(const Duration(minutes: 21)))!;
      expect(over.content.title, l.orderLiveChooseOver);
      expect(over.content.subtitle, l.orderLiveChooseOverHint);
      expect(over.content.endsAt, isNull);
      expect(over.opens, isFalse);
    });

    test('rate: the rating window countdown with «Baholash»; closed or rated — the final state', () {
      final v = _view(_completed('o1'))!;
      final until = _t0.add(const Duration(minutes: 12));
      expect(v.content.phase, OrderLivePhase.rate);
      expect(v.content.title, l.orderLiveRate);
      expect(v.content.subtitle, _service);
      expect(v.content.endsAt, until);
      expect(v.content.startedAt, until.subtract(const Duration(minutes: 15)));
      expect(v.content.step, OrderLive.stepResult);
      expect(v.actions.single.label, l.orderLiveRateAction);
      expect(v.actions.single.route, Routes.order('o1'));
      expect(v.opens, isTrue);
      expect(v.finished, isFalse);

      final closed = _view(_completed('o1'), now: _t0.add(const Duration(minutes: 13)))!;
      expect(closed.content.phase, OrderLivePhase.done);
      expect(closed.content.title, l.orderLiveDone);
      expect(closed.finished, isTrue);
      expect(closed.dismissAfter, OrderLive.doneDismiss);

      expect(_view(_row('o1', status: 'rated'))!.content.phase, OrderLivePhase.done);
    });

    test('cancelled and operator-closed: final, 2 minutes on the lock screen; unsettled orders have no island', () {
      final c = _view(_row('o1', status: 'cancelled'))!;
      expect(c.content.phase, OrderLivePhase.cancelled);
      expect(c.content.title, l.orderLiveCancelled);
      expect(c.finished, isTrue);
      expect(c.dismissAfter, OrderLive.cancelledDismiss);
      expect(_view(_row('o1', status: 'refunded'))!.content.title, l.orderLiveCancelled);

      expect(_view(_row('o1', status: 'pending_payment', settlement: 'pending')), isNull);
      expect(_view(_row('o1', status: 'new', settlement: '')), isNull);
    });

    test('review and call-center work: shown on an open island only', () {
      final review = _view(_row('o1', status: 'cancellation_review', lawyer: true))!;
      expect(review.content.phase, OrderLivePhase.review);
      expect(review.content.title, l.orderLiveReview);
      expect(review.opens, isFalse);

      final resolving = _view(_row('o1', status: 'resolution_required'))!;
      expect(resolving.content.title, l.orderLiveResolving);
      expect(resolving.opens, isFalse);
    });

    test('header: order kind, the order page, 4 steps and the reassignment stale text', () {
      final h = orderLiveHeader(
        l,
        'o1',
        actions: [const LiveAction(label: 'X', route: '/c/orders/o1')],
      );
      expect(h.kind, LiveKind.order);
      expect(h.refId, 'o1');
      expect(h.appName, l.commonAppName);
      expect(h.headline, l.orderLiveHeadline);
      expect(h.route, Routes.order('o1'));
      expect(h.steps, [l.orderLiveStepRequest, l.orderLiveStepAccepted, l.orderLiveStepWork, l.orderLiveStepResult]);
      expect(h.staleText, l.orderLiveReassigning);
      expect(h.toMap()['actions'], hasLength(1));
    });

    test('privacy: the client note, phones and sums never reach the lock screen', () {
      for (final row in [
        _awaiting('o1'),
        _accepted('o1'),
        _working('o1'),
        _completed('o1'),
        _choose('o1'),
        _row('o1', status: 'cancelled', lawyer: true),
      ]) {
        final v = _view(row)!;
        final text = [...v.content.toMap().values.whereType<String>(), for (final a in v.actions) a.label].join(' | ');
        expect(text, isNot(contains('998')), reason: row['status'] as String);
        expect(text, isNot(contains('bo\'shatishdi')), reason: row['status'] as String);
        expect(text, isNot(contains('250')), reason: row['status'] as String);
      }
      // Ism o'rnida telefon — ko'rsatilmaydi.
      final v = _view({
        ..._accepted('o1'),
        'lawyer': {'id': 'u-l', 'name': '+998 90 765 43 21'},
      })!;
      expect(v.content.person, '');
      expect(v.content.subtitle, l.orderLiveStarting);
    });

    test('a long service name is cut at a word, without "…"', () {
      final long = List.filled(20, 'shartnoma').join(' ');
      final s = _view(_awaiting('o1')..['service_title'] = long)!.content.subtitle;
      expect(s.length, lessThanOrEqualTo(OrderLive.subtitleMax));
      expect(s, isNot(contains('…')));
      expect(s.endsWith('shartnoma'), isTrue);
    });

    test('languages: texts in the app language; the service name follows the script, the name never does', () {
      final ru = lookupAppLocalizations(const Locale('ru'));
      expect(_view(_awaiting('o1'), loc: ru)!.content.title, ru.orderLiveAwaiting);
      final en = lookupAppLocalizations(const Locale('en'));
      expect(_view(_awaiting('o1'), loc: en)!.content.title, en.orderLiveAwaiting);

      final cyrl = lookupAppLocalizations(const Locale.fromSubtags(languageCode: 'uz', scriptCode: 'Cyrl'));
      final c = _view(_completed('o1'), loc: cyrl)!.content;
      expect(c.title, cyrl.orderLiveRate);
      expect(c.subtitle, startsWith('Меҳнат'), reason: 'xizmat nomi kirillda');
      // Ism — o'zgarmaydi.
      final a = _view(_accepted('o1'), loc: cyrl)!.content;
      expect(a.subtitle, startsWith('$_lawyer · '));
      expect(a.person, _lawyer);
    });
  });

  group('orderLiveAlert', () {
    LiveContent c(String phase) => LiveContent(phase: phase, title: 'T $phase', subtitle: 'S $phase');

    test('only forward moves alert, with the new title and subtitle', () {
      final a = orderLiveAlert(OrderLivePhase.awaiting, c(OrderLivePhase.accepted))!;
      expect(a.title, 'T accepted');
      expect(a.body, 'S accepted');
      expect(orderLiveAlert(OrderLivePhase.awaiting, c(OrderLivePhase.choose)), isNotNull);
      expect(orderLiveAlert(OrderLivePhase.choose, c(OrderLivePhase.accepted)), isNotNull);
      expect(orderLiveAlert(OrderLivePhase.accepted, c(OrderLivePhase.working)), isNotNull);
      expect(orderLiveAlert(OrderLivePhase.working, c(OrderLivePhase.rate)), isNotNull);
      expect(orderLiveAlert(OrderLivePhase.working, c(OrderLivePhase.done)), isNotNull);
    });

    test('no alert on first show, repeats, backward moves, closing the rating window or cancellation', () {
      expect(orderLiveAlert(null, c(OrderLivePhase.accepted)), isNull);
      expect(orderLiveAlert(OrderLivePhase.awaiting, c(OrderLivePhase.awaiting)), isNull);
      expect(orderLiveAlert(OrderLivePhase.choose, c(OrderLivePhase.awaiting)), isNull);
      expect(orderLiveAlert(OrderLivePhase.working, c(OrderLivePhase.review)), isNull);
      expect(orderLiveAlert(OrderLivePhase.review, c(OrderLivePhase.working)), isNull);
      expect(orderLiveAlert(OrderLivePhase.rate, c(OrderLivePhase.done)), isNull);
      expect(orderLiveAlert(OrderLivePhase.working, c(OrderLivePhase.cancelled)), isNull);
    });
  });

  test('isLiveEvent: order lifecycle events only (acceptance, reassignment, work, choice)', () {
    bool hit(Map<String, dynamic> e) => OrderLiveActivity.isLiveEvent(e);
    for (final name in [
      'marketplace.order_accepted',
      'marketplace.full_payment_paid',
      'marketplace.reassignment_started',
      'marketplace.reassignment_accepted',
      'marketplace.order_started',
      'marketplace.order_completed',
      'marketplace.resolution_offered',
      'marketplace.resolution_expired',
      'marketplace.purchase_rejected',
    ]) {
      expect(hit({'event': name, 'order_id': 'o1'}), isTrue, reason: name);
    }
    // Hisob-kitob bildirishnomasi buyurtma hodisasi sifatida olinmaydi (marketplace hodisalari yetadi).
    expect(
      hit({
        'event': 'notification.created',
        'notification': {
          'data': {'event': 'payment_paid', 'order_id': 'o1'},
        },
      }),
      isFalse,
    );
    expect(
      hit({
        'event': 'notification.created',
        'notification': {
          'data': {'event': 'marketplace_order_accepted', 'order_id': 'o1'},
        },
      }),
      isTrue,
    );
    expect(hit({'event': 'marketplace.seller_location_updated'}), isFalse);
    expect(hit({'event': 'marketplace.checklist_updated', 'order_id': 'o1'}), isFalse);
    expect(hit({'event': 'secure_chat.message_created'}), isFalse);
    expect(hit({'event': 'urgent_advokat.claimed'}), isFalse);
  });

  group('tracker', () {
    test('resume: a paid order waiting for the specialist opens the island with the acceptance countdown', () async {
      final e = _Env();
      e.rows = [_awaiting('o1')];
      await e.tracker.resume();

      expect(e.live.log, ['show $_k1']);
      expect(e.listCalls, 1);
      final h = e.live.created[_k1]!;
      expect(h.kind, LiveKind.order);
      expect(h.route, '/c/orders/o1');
      expect(h.staleText, l.orderLiveReassigning);
      expect(h.actions, isEmpty);
      final c = e.shown('o1')!;
      expect(c.phase, OrderLivePhase.awaiting);
      expect(c.endsAt, _t0.add(const Duration(minutes: 25)));
      expect(c.count, 0);
      expect(e.live.staleAts[_k1], _t0.add(const Duration(minutes: 25)));
      expect(e.live.relevances[_k1], OrderLive.relevance);
      expect(e.live.alerts, isEmpty);
      expect(e.state, 'o1');
      expect(e.tracker.isTracked('o1'), isTrue);
      expect(e.socket.listening, isTrue);
    });

    test('accepted (socket): recreated with «Chatni ochish»; the move alerts; the stale time is dropped', () async {
      final e = _Env();
      e.rows = [_awaiting('o1')];
      await e.tracker.resume();

      e.rows = [_accepted('o1')];
      e.socket.emit({'event': 'marketplace.order_accepted', 'order_id': 'o1'});
      await _settle(2200);

      expect(e.listCalls, 2);
      expect(e.live.log, ['show $_k1', 'end $_k1', 'show $_k1']);
      expect(e.live.created[_k1]!.actions.single.label, l.orderLiveOpenChat);
      final c = e.shown('o1')!;
      expect(c.phase, OrderLivePhase.accepted);
      expect(c.subtitle, l.orderLiveStartingWith(_lawyer));
      expect(c.person, _lawyer);
      expect(e.live.alerts[_k1]!.title, l.orderLiveAccepted);
      expect(e.live.staleAts[_k1], isNull);
    });

    test(
      'in the background the move is an update with an alert; the header is refreshed when the app returns',
      () async {
        final e = _Env();
        e.rows = [_awaiting('o1')];
        await e.tracker.resume();

        e.clock.foreground = false;
        e.rows = [_accepted('o1')];
        await e.tracker.refresh();
        expect(e.live.log, ['show $_k1', 'update $_k1']);
        expect(e.live.alerts[_k1]!.title, l.orderLiveAccepted);
        expect(e.live.created[_k1]!.actions, isEmpty, reason: 'sarlavha fonda almashmaydi');

        e.live.alerts.clear();
        e.clock.foreground = true;
        await e.tracker.resume();
        expect(e.live.log.skip(2), ['end $_k1', 'show $_k1']);
        expect(e.live.created[_k1]!.actions.single.label, l.orderLiveOpenChat);
        expect(e.live.alerts, isEmpty, reason: 'takror — alert yo\'q');

        // Sarlavha endi mos: keyingi yangilanish — oddiy.
        await e.tracker.refresh();
        expect(e.live.log.last, 'update $_k1');
      },
    );

    test('forward moves alert once; repeats and backward moves do not', () async {
      final e = _Env();
      e.rows = [_awaiting('o1')];
      await e.tracker.resume();
      e.rows = [_accepted('o1')];
      await e.tracker.refresh();
      e.live.alerts.clear();

      e.rows = [_working('o1')];
      await e.tracker.refresh();
      expect(e.live.log.last, 'update $_k1', reason: 'tugmalar o\'zgarmadi — qayta yaratilmaydi');
      final c = e.shown('o1')!;
      expect(c.phase, OrderLivePhase.working);
      expect(c.endsAt, _t0.add(const Duration(hours: 3)));
      expect(e.live.alerts[_k1]!.title, l.orderLiveWorking);

      e.live.alerts.clear();
      e.rows = [_row('o1', status: 'cancellation_review', lawyer: true, room: 'room-o1')];
      await e.tracker.refresh();
      expect(e.shown('o1')!.phase, OrderLivePhase.review);
      e.rows = [_working('o1')];
      await e.tracker.refresh();
      expect(e.shown('o1')!.phase, OrderLivePhase.working);
      expect(e.live.alerts, isEmpty);
    });

    test(
      'completed: the rating countdown with «Baholash»; the closed window ends the island (5 min, no alert)',
      () async {
        final e = _Env();
        e.rows = [_working('o1')];
        await e.tracker.resume();
        expect(e.live.log, ['show $_k1']);

        e.rows = [_completed('o1')];
        await e.tracker.refresh();
        expect(e.live.log, ['show $_k1', 'end $_k1', 'show $_k1']);
        expect(e.live.created[_k1]!.actions.single.label, l.orderLiveRateAction);
        expect(e.shown('o1')!.phase, OrderLivePhase.rate);
        expect(e.shown('o1')!.endsAt, _t0.add(const Duration(minutes: 12)));
        expect(e.live.alerts[_k1]!.title, l.orderLiveRate);

        e.live.alerts.clear();
        e.clock.now = _t0.add(const Duration(minutes: 13));
        await e.tracker.refresh();
        expect(e.live.log.last, 'end $_k1');
        expect(e.live.ended[_k1]!.phase, OrderLivePhase.done);
        expect(e.live.ended[_k1]!.title, l.orderLiveDone);
        expect(e.live.dismissed[_k1], OrderLive.doneDismiss);
        expect(e.live.alerts, isEmpty);
        expect(e.state, isNull);

        // Yakunlangani qayta ochilmaydi.
        await e.tracker.refresh();
        expect(e.live.log.last, 'end $_k1');
      },
    );

    test('work completed without a rating window: alert, then the final state', () async {
      final e = _Env();
      e.rows = [_working('o1')];
      await e.tracker.resume();
      e.rows = [_row('o1', status: 'completed', lawyer: true)];
      await e.tracker.refresh();
      expect(e.live.log, ['show $_k1', 'update $_k1', 'end $_k1']);
      expect(e.live.alerts[_k1]!.title, l.orderLiveDone);
      expect(e.live.ended[_k1]!.phase, OrderLivePhase.done);
    });

    test('cancelled: ended at once with the final state for 2 minutes, no alert', () async {
      final e = _Env();
      e.rows = [_awaiting('o1')];
      await e.tracker.resume();
      e.rows = [_row('o1', status: 'cancelled')];
      await e.tracker.refresh();

      expect(e.live.log, ['show $_k1', 'end $_k1']);
      expect(e.live.ended[_k1]!.title, l.orderLiveCancelled);
      expect(e.live.dismissed[_k1], OrderLive.cancelledDismiss);
      expect(e.live.alerts, isEmpty);
      expect(e.state, isNull);
    });

    test(
      'the acceptance deadline passes while the app is open: re-read, "another specialist" with the stale time',
      () async {
        final e = _Env();
        final real = DateTime.now().toUtc();
        final deadline = real.add(const Duration(seconds: 1));
        e.clock.now = real;
        e.rows = [_row('o1', assignment: 'waiting_seller_acceptance', deadline: deadline, minutes: 30)];
        await e.tracker.resume();
        expect(e.shown('o1')!.title, l.orderLiveAwaiting);
        // Muddat o'tdi: taymer (muddat + 0,5 s) ro'yxatni qayta o'qiydi.
        e.clock.now = real.add(const Duration(minutes: 5));
        await _settle(2200);
        expect(e.listCalls, 2);
        expect(e.shown('o1')!.title, l.orderLiveReassigning);
        expect(e.shown('o1')!.endsAt, isNull);
        expect(e.live.staleAts[_k1]!.isAtSameMomentAs(deadline), isTrue);
      },
    );

    test('a swiped-away island is not reopened in the same phase; a later phase that needs the client is', () async {
      final e = _Env();
      e.rows = [_awaiting('o1')];
      await e.tracker.resume();
      // Foydalanuvchi ekran qulfidan surib yopdi.
      e.live.open.remove(_k1);

      e.rows = [_accepted('o1')];
      await e.tracker.refresh();
      expect(e.live.log, ['show $_k1'], reason: 'qayta yaratilmaydi');
      expect(e.state, isNull);

      await e.tracker.resume();
      expect(e.live.log, ['show $_k1']);

      // Baholash — yangi bosqich, mijozdan amal kutilmoqda: yangi orol.
      e.rows = [_completed('o1')];
      await e.tracker.refresh();
      expect(e.live.log, ['show $_k1', 'show $_k1']);
      expect(e.shown('o1')!.phase, OrderLivePhase.rate);
    });

    test('a swiped-away awaiting island stays closed for the same awaiting phase', () async {
      final e = _Env();
      e.rows = [_awaiting('o1')];
      await e.tracker.resume();
      e.live.open.remove(_k1);
      await e.tracker.refresh();
      await e.tracker.resume();
      expect(e.live.log, ['show $_k1']);
    });

    test('track() (order page): shown at once without a network call; it reopens a swiped-away island', () async {
      final e = _Env();
      await e.tracker.track(_order(_awaiting('o1')));
      expect(e.live.log, ['show $_k1']);
      expect(e.listCalls, 0);

      e.live.open.remove(_k1);
      e.rows = [_awaiting('o1')];
      await e.tracker.refresh();
      expect(e.state, isNull);
      await e.tracker.track(_order(_awaiting('o1')));
      expect(e.live.log, ['show $_k1', 'show $_k1']);
      expect(e.state, 'o1');
    });

    test('track() of an order that needs nothing (accepted) does not open an island', () async {
      final e = _Env();
      await e.tracker.track(_order(_accepted('o1')));
      expect(e.live.log, isEmpty);
      expect(e.state, isNull);
    });

    test('several orders: one island for the most important one, the others are "+N"', () async {
      final e = _Env();
      e.rows = [_awaiting('o1'), _awaiting('o2', left: const Duration(minutes: 10)), _choose('o3')];
      await e.tracker.resume();
      expect(e.live.log, ['show order:o3']);
      final c = e.shown('o3')!;
      expect(c.phase, OrderLivePhase.choose);
      expect(c.count, 2);
      expect(c.countLabel, l.orderLiveMore(2));

      // Tanlov qilindi, yangi mutaxassis qabul qildi — sanoqsiz holat: muddati
      // eng yaqin kutayotgan buyurtmaga almashtiriladi.
      e.rows = [_awaiting('o1'), _awaiting('o2', left: const Duration(minutes: 10)), _accepted('o3', chat: false)];
      await e.tracker.refresh();
      expect(e.live.log, ['show order:o3', 'end order:o3', 'show order:o2']);
      expect(e.shown('o2')!.count, 1);
      expect(e.shown('o2')!.countLabel, l.orderLiveMore(1));
      expect(e.state, 'o2');
    });

    test('a counting island is not replaced by a newcomer; it only gets "+1"', () async {
      final e = _Env();
      e.rows = [_awaiting('o1')];
      await e.tracker.resume();
      e.rows = [_awaiting('o1'), _choose('o2')];
      await e.tracker.refresh();
      expect(e.live.log, ['show $_k1', 'update $_k1']);
      expect(e.shown('o1')!.count, 1);
    });

    test('opening another order\'s page does not push a counting island off; it only adds "+1"', () async {
      final e = _Env();
      e.rows = [_awaiting('o1')];
      await e.tracker.resume();
      await e.tracker.track(_order(_working('o2')));
      expect(e.live.log, ['show $_k1', 'update $_k1']);
      expect(e.state, 'o1');
      expect(e.shown('o1')!.count, 1);
    });

    test('order page (iOS): the loaded order reaches the island at once, without the list', () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      final e = _Env(live: _IosLive());
      e.api.routes['GET /marketplace/me/orders/o1'] = (_, _) => {'order': _awaiting('o1')};
      final sub = e.c.listen(orderDetailProvider('o1'), (_, _) {});
      addTearDown(sub.close);
      await e.c.read(orderDetailProvider('o1').future);
      await _settle(50);
      expect(e.live.log, ['show $_k1']);
      expect(e.listCalls, 0);
      expect(e.state, 'o1');
    });

    test('order page without Live Activity (Android, tests): the island is not touched', () async {
      final e = _Env();
      e.api.routes['GET /marketplace/me/orders/o1'] = (_, _) => {'order': _awaiting('o1')};
      final sub = e.c.listen(orderDetailProvider('o1'), (_, _) {});
      addTearDown(sub.close);
      await e.c.read(orderDetailProvider('o1').future);
      await _settle(50);
      expect(e.live.log, isEmpty);
    });

    test('in the background the island is not switched to another order', () async {
      final e = _Env();
      e.rows = [_awaiting('o1')];
      await e.tracker.resume();
      e.rows = [_accepted('o1', chat: false)];
      await e.tracker.refresh();
      e.clock.foreground = false;
      e.rows = [_accepted('o1', chat: false), _awaiting('o2')];
      await e.tracker.refresh();
      expect(e.live.log, ['show $_k1', 'update $_k1', 'update $_k1']);
      expect(e.state, 'o1');
      expect(e.shown('o1')!.count, 1);
    });

    test('in the background a new island cannot open (iOS): it opens when the app returns', () async {
      final e = _Env();
      e.clock.foreground = false;
      e.live.foreground = false;
      e.rows = [_awaiting('o1')];
      await e.tracker.refresh();
      expect(e.live.log, ['show $_k1']);
      expect(e.live.open, isEmpty);
      expect(e.state, isNull);

      e.clock.foreground = true;
      e.live.foreground = true;
      await e.tracker.resume();
      expect(e.live.log, ['show $_k1', 'show $_k1']);
      expect(e.state, 'o1');
    });

    test('a network error keeps the island; a deleted order (coded 404) ends it at once', () async {
      final e = _Env();
      e.rows = [_awaiting('o1')];
      await e.tracker.resume();

      e.listError = ApiError.network();
      await e.tracker.refresh();
      expect(e.live.log, ['show $_k1']);
      expect(e.state, 'o1');

      e.listError = null;
      e.rows = [];
      e.api.routes['GET /marketplace/me/orders/o1'] = (_, _) =>
          throw ApiError(404, message: 'Buyurtma topilmadi', code: 'order_not_found');
      await e.tracker.refresh();
      expect(e.live.log, ['show $_k1', 'end $_k1']);
      expect(e.live.ended[_k1], isNull);
      expect(e.state, isNull);
    });

    test('the tracked order missing from the first page is read by id', () async {
      final e = _Env();
      e.rows = [_awaiting('o1')];
      await e.tracker.resume();
      e.rows = [];
      e.api.routes['GET /marketplace/me/orders/o1'] = (_, _) => {'order': _accepted('o1')};
      await e.tracker.refresh();
      expect(e.api.count('GET /marketplace/me/orders/o1'), 1);
      expect(e.shown('o1')!.phase, OrderLivePhase.accepted);
    });

    test(
      'socket: lifecycle events are debounced into one read; other events and location updates are ignored',
      () async {
        final e = _Env();
        e.rows = [_awaiting('o1')];
        await e.tracker.resume();
        await _settle(2100);

        e.socket.emit({'event': 'marketplace.seller_location_updated', 'order_id': 'o1'});
        e.socket.emit({'event': 'secure_chat.message_created', 'room_id': 'r'});
        await _settle();
        expect(e.listCalls, 1);

        e.socket.emit({'event': 'marketplace.order_started', 'order_id': 'o1'});
        e.socket.emit({
          'event': 'notification.created',
          'notification': {
            'data': {'event': 'payment_paid', 'order_id': 'o1'},
          },
        });
        await _settle();
        expect(e.listCalls, 2);

        e.socket.reconnect();
        await _settle(2100);
        expect(e.listCalls, 3);
      },
    );

    test('a language switch recreates the island in the new language', () async {
      final e = _Env();
      e.rows = [_awaiting('o1')];
      await e.tracker.resume();

      (e.c.read(localeProvider.notifier) as _Lang).use(const Locale('ru'));
      await _settle(50);
      final ru = lookupAppLocalizations(const Locale('ru'));
      expect(e.live.log, ['show $_k1', 'end $_k1', 'show $_k1']);
      expect(e.live.created[_k1]!.headline, ru.orderLiveHeadline);
      expect(e.live.created[_k1]!.staleText, ru.orderLiveReassigning);
      expect(e.shown('o1')!.title, ru.orderLiveAwaiting);
      expect(e.listCalls, 1, reason: 'til almashishi tarmoqqa chiqmaydi');

      final cyrl = const Locale.fromSubtags(languageCode: 'uz', scriptCode: 'Cyrl');
      (e.c.read(localeProvider.notifier) as _Lang).use(cyrl);
      await _settle(50);
      expect(e.live.log.skip(3), ['end $_k1', 'show $_k1']);
      expect(e.live.created[_k1]!.headline, lookupAppLocalizations(cyrl).orderLiveHeadline);
    });

    test('a language switch does not bring back a swiped-away island', () async {
      final e = _Env();
      e.rows = [_awaiting('o1')];
      await e.tracker.resume();
      e.live.open.remove(_k1);
      (e.c.read(localeProvider.notifier) as _Lang).use(const Locale('en'));
      await _settle(50);
      expect(e.live.log, ['show $_k1']);
      expect(e.state, isNull);
    });

    test(
      'cold start: the open island is adopted without an alert; leftovers are ended (finished — final state)',
      () async {
        final e = _Env();
        e.live.open[_k1] = const LiveContent(phase: OrderLivePhase.awaiting, title: 'old');
        e.live.open['order:o2'] = const LiveContent(phase: OrderLivePhase.working, title: 'old');
        e.live.open['urgent:u1'] = const LiveContent(phase: 'searching', title: 'urgent');
        e.rows = [_awaiting('o1'), _row('o2', status: 'cancelled')];
        await e.tracker.resume();

        expect(e.live.log, unorderedEquals(['end order:o2', 'update $_k1']));
        expect(e.live.ended['order:o2']!.phase, OrderLivePhase.cancelled);
        expect(e.live.dismissed['order:o2'], OrderLive.cancelledDismiss);
        expect(e.shown('o1')!.phase, OrderLivePhase.awaiting);
        expect(e.live.alerts, isEmpty);
        expect(e.live.open.containsKey('urgent:u1'), isTrue);
        expect(e.state, 'o1');
      },
    );

    test('cold start: an adopted island that needs a button is recreated once', () async {
      final e = _Env();
      e.live.open[_k1] = const LiveContent(phase: OrderLivePhase.awaiting, title: 'old');
      e.rows = [_accepted('o1')];
      await e.tracker.resume();
      expect(e.live.log, ['end $_k1', 'show $_k1']);
      expect(e.live.created[_k1]!.actions.single.label, l.orderLiveOpenChat);
      expect(e.live.alerts, isEmpty, reason: 'oldingi holat noma\'lum');

      await e.tracker.refresh();
      expect(e.live.log, ['end $_k1', 'show $_k1', 'update $_k1']);
    });

    test('no Live Activity on the device (Android, switched off): no requests and no calls', () async {
      final e = _Env();
      e.live.on = false;
      e.rows = [_awaiting('o1')];
      await e.tracker.resume();
      await e.tracker.refresh();
      await e.tracker.track(_order(_awaiting('o1')));
      expect(e.api.calls, isEmpty);
      expect(e.live.log, isEmpty);
      expect(e.state, isNull);
    });

    test('an advocate or lawyer: nothing happens', () async {
      final e = _Env(role: 'advokat');
      e.rows = [_awaiting('o1')];
      await e.tracker.resume();
      await e.tracker.track(_order(_awaiting('o1')));
      expect(e.api.calls, isEmpty);
      expect(e.live.log, isEmpty);
      expect(e.socket.listening, isFalse);
    });

    test('sign-out (or another account): tracking resets and socket events are ignored', () async {
      final e = _Env();
      e.rows = [_awaiting('o1')];
      await e.tracker.resume();
      expect(e.socket.listening, isTrue);

      (e.c.read(sessionProvider.notifier) as _Session).become(const SessionState(status: AuthStatus.signedOut));
      await Future<void>.delayed(Duration.zero);
      expect(e.state, isNull);
      expect(e.socket.listening, isFalse);

      e.socket.emit({'event': 'marketplace.order_accepted', 'order_id': 'o1'});
      await _settle();
      expect(e.listCalls, 1);
    });

    test('Live Activities switched back on in settings: re-read and shown again', () async {
      final e = _Env();
      e.rows = [_awaiting('o1')];
      await e.tracker.resume();
      e.live.open.clear();
      e.live.emitEnablement(false);
      await Future<void>.delayed(Duration.zero);

      e.live.emitEnablement(true);
      await _settle(50);
      expect(e.live.log, ['show $_k1', 'show $_k1']);
      expect(e.state, 'o1');
    });
  });
}
