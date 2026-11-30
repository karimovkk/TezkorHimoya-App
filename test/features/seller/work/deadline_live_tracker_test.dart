import 'dart:async';
import 'dart:ui' show Locale;

import 'package:fake_async/fake_async.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:tezkor_himoya_app/core/live_activity/live_activity_service.dart';
import 'package:tezkor_himoya_app/core/live_activity/live_content.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/providers.dart';
import 'package:tezkor_himoya_app/core/realtime/user_socket.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/session/app_user.dart';
import 'package:tezkor_himoya_app/core/session/seller_access.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/storage/prefs.dart';
import 'package:tezkor_himoya_app/features/seller/logic/cabinet/cabinet_controller.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/answer_controller.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/deadline_live.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/deadline_live_tracker.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/new_order_alert_controller.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/new_order_cue.dart';

import '../../../helpers/fake_live_activity.dart';
import 'work_fakes.dart';

/// Testlar soati: [_t0] + fakeAsync'da o'tgan vaqt.
final _t0 = DateTime.utc(2026, 11, 15, 10);
const _min = Duration(minutes: 1);

/// Fake ustiga `staleAt`, `relevance`, `dismissAfter`, har ochilish sarlavhasi
/// va ochilishdagi alert ham yoziladi.
class _Live extends FakeLiveActivityService {
  final staleAts = <String, DateTime?>{};
  final relevances = <String, double>{};
  final dismissals = <String, Duration>{};
  final shownHeaders = <LiveHeader>[];
  final showAlerts = <String, LiveAlert?>{};

  /// Yangilash shu xato bilan muvaffaqiyatsiz (orol ochiq qoladi) — kanal xatosi.
  LiveError? failUpdate;

  @override
  Future<bool> show(
    LiveHeader header,
    LiveContent content, {
    LiveAlert? alert,
    DateTime? staleAt,
    double relevance = 0,
  }) {
    final k = FakeLiveActivityService.key(header.kind, header.refId);
    staleAts[k] = staleAt;
    relevances[k] = relevance;
    shownHeaders.add(header);
    showAlerts[k] = alert;
    return super.show(header, content, alert: alert, staleAt: staleAt, relevance: relevance);
  }

  @override
  Future<bool> update(
    LiveKind kind,
    String refId,
    LiveContent content, {
    LiveAlert? alert,
    DateTime? staleAt,
    double relevance = 0,
  }) {
    final k = FakeLiveActivityService.key(kind, refId);
    staleAts[k] = staleAt;
    relevances[k] = relevance;
    final fail = failUpdate;
    if (fail != null && open.containsKey(k)) {
      log.add('update-failed $k');
      liveErrors[k] = fail;
      return Future.value(false);
    }
    return super.update(kind, refId, content, alert: alert, staleAt: staleAt, relevance: relevance);
  }

  @override
  Future<void> end(LiveKind kind, String refId, {LiveContent? last, Duration dismissAfter = Duration.zero}) {
    dismissals[FakeLiveActivityService.key(kind, refId)] = dismissAfter;
    return super.end(kind, refId, last: last, dismissAfter: dismissAfter);
  }
}

/// Soxta `/ws/users/me`: hodisalar va qayta ulanish testdan.
class _Socket implements UserSocket {
  final frames = StreamController<Map<String, dynamic>>.broadcast(sync: true);
  final again = StreamController<void>.broadcast(sync: true);

  @override
  Stream<Map<String, dynamic>> get events => frames.stream;

  @override
  Stream<Map<String, dynamic>> on(String prefix) =>
      events.where((m) => (m['event'] as String? ?? '').startsWith(prefix));

  @override
  Stream<void> get reconnected => again.stream;

  @override
  bool get isOpen => true;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Holatini test almashtiradigan sessiya (kabinet "yangilanishi").
class _Session extends SessionController {
  _Session(this._initial);
  final SessionState _initial;

  @override
  SessionState build() => _initial;

  void put(SessionState s) => state = s;
}

class _Locale extends LocaleController {
  @override
  Locale build() => const Locale('uz');

  void put(Locale l) => state = l;
}

class _Cue implements NewOrderCue {
  final played = <NewOrderCueKind>[];

  @override
  Future<void> play(NewOrderCueKind kind) async => played.add(kind);
}

/// Kabinetdagi `new_orders[]` qatori; [due] — javob muddatigacha ([_t0] dan).
Map<String, dynamic> _order(
  String id, {
  Duration? due,
  String? question,
  String source = 'marketplace',
  Duration? created = const Duration(minutes: -5),
  int? minutes,
  String? service,
}) => {
  'id': id,
  'source': source,
  'status': 'sent_to_seller',
  'service': {'name': service ?? 'Xizmat $id'},
  'details': {'question': ?question, 'seller_response_minutes': ?minutes},
  if (created != null) 'created_at': _t0.add(created).toIso8601String(),
  if (due != null) 'acceptance_deadline_at': _t0.add(due).toIso8601String(),
};

Map<String, dynamic> _cabinet(List<Map<String, dynamic>> orders, {bool limited = false, bool accept = true}) => {
  'account_status': 'active',
  'limited_access': limited,
  'available_actions': {'accept_orders': accept},
  'new_orders': orders,
};

SessionState _seller(
  List<Map<String, dynamic>> orders, {
  String role = 'advokat',
  bool limited = false,
  bool accept = true,
}) => SessionState(
  status: AuthStatus.signedIn,
  user: AppUser.fromJson({'id': 'u-1', 'role': role, 'name': 'Dilshod Rahimov'}),
  seller: SellerAccess.fromJson(_cabinet(orders, limited: limited, accept: accept)),
);

final _client = SessionState(
  status: AuthStatus.signedIn,
  user: AppUser.fromJson(const {'id': 'c-1', 'role': 'client', 'name': 'Mijoz'}),
);

Map<String, dynamic> _assigned(String id, {Duration due = const Duration(minutes: 30), String? service}) => {
  'event': 'marketplace.assignment_received',
  'order_id': id,
  'work_id': 'MP-$id',
  'service_title': service ?? 'Xizmat $id',
  'acceptance_deadline_at': _t0.add(due).toIso8601String(),
};

/// Tracker `app.dart` dagi kabi faqat tinglanadi; vaqt — fakeAsync.
class _Rig {
  _Rig(
    this.async, {
    required SessionState session,
    required Prefs prefs,
    _Live? live,
    Map<String, WorkRoute> routes = const {},
  }) : live = live ?? _Live(),
       session = _Session(session) {
    cabinetOrders = [];
    api = FakeWorkApi({
      'GET /marketplace/me/orders': (_, _) => {'items': const <Object>[], 'count': 0},
      'GET /orders': (_, _) => {'orders': const <Object>[]},
      'GET /lawyers/me/cabinet': (_, _) => _cabinet(cabinetOrders),
      ...routes,
    });
    c = ProviderContainer(
      overrides: [
        apiClientProvider.overrideWithValue(api),
        userSocketProvider.overrideWithValue(socket),
        sessionProvider.overrideWith(() => this.session),
        liveActivityProvider.overrideWithValue(this.live),
        localeProvider.overrideWith(_Locale.new),
        appResumesProvider.overrideWithValue(resumes.stream),
        prefsProvider.overrideWithValue(prefs),
        newOrderHeldProvider.overrideWithValue(false),
        newOrderCueProvider.overrideWithValue(cue),
        sellerDeadlineLiveActivityProvider.overrideWith(() => DeadlineLiveTracker(now: () => now)),
        newOrderAlertProvider.overrideWith(() => NewOrderAlertController(now: () => now)),
      ],
      retry: (_, _) => null,
    );
    c.listen(sellerDeadlineLiveActivityProvider, (_, _) {});
    settle();
  }

  final FakeAsync async;
  final _Live live;
  final _Session session;
  final socket = _Socket();
  final resumes = StreamController<void>.broadcast(sync: true);
  final cue = _Cue();
  late final FakeWorkApi api;
  late final ProviderContainer c;

  /// `GET /lawyers/me/cabinet` javobidagi yangi buyurtmalar.
  late List<Map<String, dynamic>> cabinetOrders;

  DateTime get now => _t0.add(async.elapsed);

  void settle([Duration d = Duration.zero]) {
    async.flushMicrotasks();
    async.elapse(d);
    async.flushMicrotasks();
  }

  void emit(Map<String, dynamic> ev) {
    socket.frames.add(ev);
    settle();
  }

  int get cabinetReads => api.count('GET /lawyers/me/cabinet');

  void dispose() {
    c.dispose();
    settle();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Prefs prefs;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = Prefs(await SharedPreferences.getInstance());
  });

  test('navbat: muddati eng yaqini — bitta orol, "+1 buyurtma", "Javob berish" tugmasi, faqat xizmat nomi', () {
    fakeAsync((async) {
      final r = _Rig(
        async,
        prefs: prefs,
        session: _seller([
          _order('late', due: _min * 25),
          _order('soon', due: _min * 10, question: 'Mehnat nizosi'),
          _order('none'),
          _order('over', due: -_min),
        ]),
      );

      expect(r.live.log, ['show deadline:soon']);
      final header = r.live.headers['deadline:soon']!;
      expect(header.route, Routes.sellerOrder('soon'));
      expect(header.staleText, 'Javob muddati tugadi');
      expect(header.actions.single.label, 'Javob berish');
      expect(header.actions.single.route, Routes.sellerOrder('soon'));
      final content = r.live.contentOf(LiveKind.deadline, 'soon')!;
      expect(content.phase, DeadlineLivePhase.waiting);
      expect(content.title, 'Buyurtmaga javob bering');
      expect(content.subtitle, 'Xizmat soon', reason: 'xizmat nomi, mijoz savoli emas');
      expect(content.startedAt, _t0.subtract(const Duration(minutes: 5)));
      expect(content.endsAt, _t0.add(_min * 10));
      expect(content.count, 1, reason: '"late" ham kutmoqda; muddatsiz va o\'tgani — sanalmaydi');
      expect(content.countLabel, '+1 buyurtma');
      expect(r.live.staleAts['deadline:soon'], _t0.add(_min * 10));
      expect(r.live.relevances['deadline:soon'], DeadlineLive.relevance);
      expect(r.c.read(sellerDeadlineLiveActivityProvider), 'soon');
      // Yangi buyurtma oynasi shu kuzatuvchi bilan tirik.
      expect(r.c.read(newOrderAlertProvider.exists), isTrue);

      // Xuddi shu kabinet qayta kelsa — hech narsa yuborilmaydi.
      r.session.put(
        _seller([_order('late', due: _min * 25), _order('soon', due: _min * 10, question: 'Mehnat nizosi')]),
      );
      r.settle();
      expect(r.live.log, ['show deadline:soon']);
      r.dispose();
    });
  });

  test('assignment_received: orol payload\'dan DARHOL ochiladi, keyin kabinet tasdiqlaydi', () {
    fakeAsync((async) {
      final r = _Rig(async, prefs: prefs, session: _seller(const []));
      expect(r.live.log, isEmpty);

      r.cabinetOrders = [_order('p1', due: _min * 30, created: Duration.zero, service: 'Ajrashish')];
      r.emit(_assigned('p1', service: 'Ajrashish'));
      // Kabinet hali o'qilmagan — orol esa ochiq.
      expect(r.cabinetReads, 0);
      expect(r.live.log, ['show deadline:p1']);
      expect(r.live.showAlerts['deadline:p1']?.title, 'Sizga yangi buyurtma keldi');
      final first = r.live.contentOf(LiveKind.deadline, 'p1')!;
      expect(first.subtitle, 'Ajrashish');
      expect(first.endsAt, _t0.add(_min * 30));
      expect(first.startedAt, _t0, reason: 'oyna noma\'lum — muddat − 30 daqiqa');

      // 300 ms dan keyin kabinet o'qiladi va solishtiriladi — qayta ochilmaydi.
      r.settle(const Duration(milliseconds: 400));
      expect(r.cabinetReads, 1);
      expect(r.live.log, ['show deadline:p1']);
      expect(r.c.read(sellerDeadlineLiveActivityProvider), 'p1');
      r.dispose();
    });
  });

  test('bildirishnoma ichidagi marketplace_assignment_received ham darhol ochadi', () {
    fakeAsync((async) {
      final r = _Rig(async, prefs: prefs, session: _seller(const []));
      r.emit({
        'event': 'notification.created',
        'notification': {
          'id': 'n-1',
          'data': {
            'event': 'marketplace_assignment_received',
            'order_id': 'p2',
            'service_title': 'Konsultatsiya',
            'acceptance_deadline_at': _t0.add(_min * 20).toIso8601String(),
          },
        },
      });
      expect(r.live.log, ['show deadline:p2']);
      r.dispose();
    });
  });

  test('tasdiqlanmagan payload: yangi kabinetda yo\'q va 20 s o\'tdi — "Endi javob kerak emas"', () {
    fakeAsync((async) {
      final r = _Rig(async, prefs: prefs, session: _seller(const []));
      r.emit(_assigned('p1'));
      expect(r.live.log, ['show deadline:p1']);

      r.settle(const Duration(seconds: 5));
      expect(r.cabinetReads, 1);
      expect(r.live.log, ['show deadline:p1'], reason: 'hali kutiladi');

      r.settle(const Duration(seconds: 16));
      expect(r.live.log, ['show deadline:p1', 'end deadline:p1']);
      final last = r.live.ended['deadline:p1']!;
      expect(last.phase, DeadlineLivePhase.answered);
      expect(last.title, 'Endi javob kerak emas');
      expect(r.live.dismissals['deadline:p1'], DeadlineLive.answeredFor);
      r.dispose();
    });
  });

  test('ilova fonda ochilmadi — fondan qaytganda (o\'z kuzatuvchisi) qayta ochiladi va kabinet o\'qiladi', () {
    fakeAsync((async) {
      final live = _Live()..foreground = false;
      final r = _Rig(
        async,
        prefs: prefs,
        live: live,
        session: _seller([_order('a', due: _min * 10)]),
      );
      r.cabinetOrders = [_order('a', due: _min * 10)];
      expect(r.live.log, isNotEmpty);
      expect(r.live.log.toSet(), {'show deadline:a'}, reason: 'har tekshiruvda urinib ko\'riladi');
      expect(r.live.open, isEmpty, reason: 'iOS: fonda yangi Live Activity ochilmaydi');
      expect(r.c.read(sellerDeadlineLiveActivityProvider), 'a');

      final tries = r.live.log.length;
      r.live.foreground = true;
      r.resumes.add(null);
      r.settle(const Duration(milliseconds: 400));
      expect(r.live.log.skip(tries).first, 'show deadline:a');
      expect(r.live.open.keys, ['deadline:a']);
      expect(r.live.log.where((e) => e.startsWith('end')), isEmpty);
      expect(r.cabinetReads, 1, reason: 'qaytganda kabinet ham yangilanadi');
      r.dispose();
    });
  });

  test('socket qayta ulandi — kabinet qayta o\'qiladi (to\'lqin bitta so\'rov, oralig\'i ≥ 2 s)', () {
    fakeAsync((async) {
      final r = _Rig(
        async,
        prefs: prefs,
        session: _seller([_order('a', due: _min * 10)]),
      );
      r.cabinetOrders = [_order('a', due: _min * 10)];
      r.socket.again
        ..add(null)
        ..add(null);
      r.settle(const Duration(milliseconds: 400));
      expect(r.cabinetReads, 1);

      r.socket.again.add(null);
      r.settle(const Duration(milliseconds: 400));
      expect(r.cabinetReads, 1, reason: 'oldingisidan 2 s o\'tmagan');
      r.settle(const Duration(seconds: 2));
      expect(r.cabinetReads, 2);
      r.dispose();
    });
  });

  test('qayta qurilish (til almashdi) so\'ralgan qayta o\'qishni yo\'qotmaydi', () {
    fakeAsync((async) {
      final r = _Rig(
        async,
        prefs: prefs,
        session: _seller([_order('a', due: _min * 10)]),
      );
      r.cabinetOrders = [_order('a', due: _min * 10)];
      r.emit({'event': 'marketplace.order_accepted', 'order_id': 'zz'});
      (r.c.read(localeProvider.notifier) as _Locale).put(const Locale('en'));
      r.settle(const Duration(milliseconds: 400));
      expect(r.cabinetReads, 1);
      r.dispose();
    });
  });

  test('assignment_deadline_soon — orol kattalashadi: "Javob uchun 5 daqiqa qoldi"', () {
    fakeAsync((async) {
      final r = _Rig(
        async,
        prefs: prefs,
        session: _seller([_order('a', due: _min * 5)]),
      );
      r.emit({'event': 'marketplace.assignment_deadline_soon', 'order_id': 'a', 'minutes_left': 5});
      // Bildirishnoma ichidagi takrori — orol ikkinchi marta kattalashmaydi.
      r.emit({
        'event': 'notification.created',
        'notification': {
          'data': {'event': 'marketplace_assignment_deadline_soon', 'order_id': 'a', 'minutes_left': 5},
        },
      });
      expect(r.live.log, ['show deadline:a', 'update deadline:a']);
      expect(r.live.alerts['deadline:a']?.title, 'Javob uchun 5 daqiqa qoldi');
      expect(r.live.alerts['deadline:a']?.body, 'Xizmat a');
      r.dispose();
    });
  });

  test('qayta biriktirildi — "Buyurtma boshqa mutaxassisga o\'tdi", keyingisi ochiladi', () {
    fakeAsync((async) {
      final r = _Rig(
        async,
        prefs: prefs,
        session: _seller([_order('a', due: _min * 10), _order('b', due: _min * 20)]),
      );
      r.cabinetOrders = [_order('b', due: _min * 20)];
      r.emit({'event': 'marketplace.reassignment_started', 'order_id': 'a'});
      r.settle(const Duration(milliseconds: 400));
      expect(r.live.log, ['show deadline:a', 'end deadline:a', 'show deadline:b']);
      final last = r.live.ended['deadline:a']!;
      expect(last.phase, DeadlineLivePhase.reassigned);
      expect(last.title, "Buyurtma boshqa mutaxassisga o'tdi");
      expect(r.live.dismissals['deadline:a'], DeadlineLive.answeredFor);
      r.dispose();
    });
  });

  // 2026-11-21 (MOBILE §3, §8; PART2 "Orders"): call-markaz buyurtmani boshqa
  // advokatga o'tkazdi — orol kabinetni kutmasdan DARHOL yopiladi.
  test('assignment_revoked — kabinetni kutmasdan "Buyurtma boshqa mutaxassisga o\'tdi", keyingisi ochiladi', () {
    fakeAsync((async) {
      final r = _Rig(
        async,
        prefs: prefs,
        session: _seller([_order('a', due: _min * 10), _order('b', due: _min * 20)]),
      );
      expect(r.live.log, ['show deadline:a']);
      // Kabinet hali eski ("a" bor) — baribir darhol yopiladi.
      r.cabinetOrders = [_order('a', due: _min * 10), _order('b', due: _min * 20)];
      r.emit({
        'event': 'marketplace.assignment_revoked',
        'order_id': 'a',
        'reason': 'reassigned',
        'revoked_at': _t0.toIso8601String(),
      });
      expect(r.cabinetReads, 0, reason: 'kabinet hali o\'qilmagan');
      expect(r.live.log, ['show deadline:a', 'end deadline:a', 'show deadline:b']);
      final last = r.live.ended['deadline:a']!;
      expect(last.phase, DeadlineLivePhase.reassigned);
      expect(last.title, "Buyurtma boshqa mutaxassisga o'tdi");
      expect(r.live.dismissals['deadline:a'], DeadlineLive.answeredFor);
      expect(r.c.read(answerProvider).isRevoked('a'), isTrue);
      expect(r.c.read(answerProvider).revoked['a'], _t0, reason: 'revoked_at');
      // Kabinet qayta o'qiladi (eskirgan qator bilan ham orol qaytmaydi).
      r.settle(const Duration(milliseconds: 400));
      expect(r.cabinetReads, 1);
      expect(r.live.log, ['show deadline:a', 'end deadline:a', 'show deadline:b']);
      expect(r.c.read(sellerDeadlineLiveActivityProvider), 'b');
      r.dispose();
    });
  });

  test('bildirishnoma ichidagi marketplace_assignment_revoked ham; yana biriktirilsa — orol qaytadi', () {
    fakeAsync((async) {
      final r = _Rig(
        async,
        prefs: prefs,
        session: _seller([_order('a', due: _min * 10)]),
      );
      r.emit({
        'event': 'notification.created',
        'notification': {
          'id': 'n1',
          'data': {'event': 'marketplace_assignment_revoked', 'order_id': 'a', 'reason': 'reassigned'},
        },
      });
      expect(r.live.ended['deadline:a']?.phase, DeadlineLivePhase.reassigned);
      expect(r.c.read(sellerDeadlineLiveActivityProvider), isNull);
      // Call-markaz uni yangi muddat bilan qaytardi.
      r.cabinetOrders = [_order('a', due: _min * 40)];
      r.emit(_assigned('a', due: _min * 40));
      expect(r.c.read(answerProvider).isRevoked('a'), isFalse, reason: 'belgi olinadi');
      // Kabinet yangi muddat bilan o'qilgach — yangi orol.
      r.settle(const Duration(milliseconds: 400));
      expect(r.live.log.last, 'show deadline:a');
      expect(r.live.contentOf(LiveKind.deadline, 'a')?.endsAt, _t0.add(_min * 40));
      r.dispose();
    });
  });

  test('service_chat_opened (qabul qilindi) — "Buyurtma qabul qilindi"', () {
    fakeAsync((async) {
      final r = _Rig(
        async,
        prefs: prefs,
        session: _seller([_order('a', due: _min * 10)]),
      );
      r.cabinetOrders = const [];
      r.emit({'event': 'marketplace.service_chat_opened', 'order_id': 'a', 'room_id': 'r1'});
      r.settle(const Duration(milliseconds: 400));
      expect(r.live.ended['deadline:a']?.phase, DeadlineLivePhase.accepted);
      expect(r.live.ended['deadline:a']?.title, 'Buyurtma qabul qilindi');
      r.dispose();
    });
  });

  test('boshqa joyda qabul qilindi (order_accepted) — "Buyurtma qabul qilindi"', () {
    fakeAsync((async) {
      final r = _Rig(
        async,
        prefs: prefs,
        session: _seller([_order('a', due: _min * 10)]),
      );
      r.emit({'event': 'marketplace.order_accepted', 'order_id': 'a'});
      r.settle(const Duration(milliseconds: 400));
      expect(r.live.ended['deadline:a']?.phase, DeadlineLivePhase.accepted);
      expect(r.live.ended['deadline:a']?.title, 'Buyurtma qabul qilindi');
      r.dispose();
    });
  });

  test('shu ilovadagi javob natijasi: qabul, rad, 409 va muddat — har biri o\'z matni bilan', () {
    final cases = <String, (Object? Function(), String, String)>{
      'accept': (() => const <String, dynamic>{}, DeadlineLivePhase.accepted, 'Buyurtma qabul qilindi'),
      'decline': (() => const <String, dynamic>{}, DeadlineLivePhase.declined, 'Buyurtma rad etildi'),
      'taken': (() => throw ApiError(409), DeadlineLivePhase.taken, 'Buyurtmani boshqa mutaxassis oldi'),
      'late': (
        () => throw ApiError(422, code: 'assignment_response_deadline_expired'),
        DeadlineLivePhase.expired,
        'Javob muddati tugadi',
      ),
    };
    for (final MapEntry(key: name, value: (reply, phase, title)) in cases.entries) {
      // Har holat — toza xotira (oldingisi "a" ni yakunlangan deb yozgan).
      unawaited(prefs.setSellerLiveDone('u-1', const {}));
      fakeAsync((async) {
        final decline = name == 'decline';
        final r = _Rig(
          async,
          prefs: prefs,
          session: _seller([_order('a', due: _min * 10)]),
          routes: {'POST /orders/a/accept': (_, _) => reply(), 'POST /orders/a/decline': (_, _) => reply()},
        );
        r.cabinetOrders = [_order('a', due: _min * 10)];
        final answers = r.c.read(answerProvider.notifier);
        final deadline = _t0.add(_min * 10);
        unawaited(
          decline
              ? answers.decline('a', reasonCode: 'busy', deadline: deadline)
              : answers.accept('a', deadline: deadline),
        );
        r.settle();
        expect(r.live.log, ['show deadline:a', 'end deadline:a'], reason: name);
        final last = r.live.ended['deadline:a']!;
        expect(last.phase, phase, reason: name);
        expect(last.title, title, reason: name);
        expect(
          r.live.dismissals['deadline:a'],
          phase == DeadlineLivePhase.expired ? DeadlineLive.expiredFor : DeadlineLive.answeredFor,
          reason: name,
        );
        r.dispose();
      });
    }
  });

  test('halqa oynasi — seller_response_minutes (30 qattiq emas)', () {
    fakeAsync((async) {
      final r = _Rig(
        async,
        prefs: prefs,
        session: _seller([_order('a', due: _min * 40, minutes: 45)]),
      );
      final content = r.live.contentOf(LiveKind.deadline, 'a')!;
      expect(content.startedAt, _t0.add(_min * 40).subtract(_min * 45));
      r.dispose();
    });
  });

  // 2026-11-21 (MOBILE §8): kabinet qatorida oyna tepada keladi.
  test('halqa oynasi — kabinet qatorining tepadagi seller_response_minutes', () {
    fakeAsync((async) {
      final row = {..._order('a', due: _min * 20), 'seller_response_minutes': 25};
      final r = _Rig(async, prefs: prefs, session: _seller([row]));
      final content = r.live.contentOf(LiveKind.deadline, 'a')!;
      expect(content.startedAt, _t0.add(_min * 20).subtract(_min * 25));
      r.dispose();
    });
  });

  test('muddat vaqtida (ilova ochiq) — "Javob muddati tugadi" (5 daqiqa), navbatdagisi ochiladi', () {
    fakeAsync((async) {
      final r = _Rig(
        async,
        prefs: prefs,
        session: _seller([_order('a', due: _min), _order('b', due: _min * 30)]),
      );
      expect(r.live.log, ['show deadline:a']);
      r.settle(const Duration(seconds: 61));
      expect(r.live.log, ['show deadline:a', 'end deadline:a', 'show deadline:b']);
      expect(r.live.ended['deadline:a']!.phase, DeadlineLivePhase.expired);
      expect(r.live.ended['deadline:a']!.title, 'Javob muddati tugadi');
      expect(r.live.dismissals['deadline:a'], DeadlineLive.expiredFor);
      expect(r.c.read(sellerDeadlineLiveActivityProvider), 'b');
      r.dispose();
    });
  });

  test('surib yopilgani qayta ochilmaydi — ilova qayta ochilganda ham (Prefs, muddatgacha)', () {
    fakeAsync((async) {
      final r = _Rig(
        async,
        prefs: prefs,
        session: _seller([_order('a', due: _min * 10)]),
      );
      r.live.open.remove('deadline:a'); // ekran qulfidan surib yopildi
      r.session.put(_seller([_order('a', due: _min * 10), _order('b', due: _min * 20)]));
      r.settle();
      expect(r.live.log, ['show deadline:a', 'show deadline:b']);
      expect(prefs.sellerLiveDone('u-1').keys, contains('a'));
      r.dispose();
    });

    // Ilova qayta ochildi: "a" yana ochilmaydi, "b" — ochiladi.
    fakeAsync((async) {
      final r = _Rig(
        async,
        prefs: prefs,
        session: _seller([_order('a', due: _min * 10), _order('b', due: _min * 20)]),
      );
      expect(r.live.log, ['show deadline:b']);
      r.dispose();
    });

    // Boshqa hisob — eslatma unga o'tmaydi.
    expect(prefs.sellerLiveDone('u-2'), isEmpty);
  });

  test('yangilash boshqa sabab bilan o\'tmasa (kanal xatosi) — orol "surib yopilgan" hisoblanmaydi, keyin yana yangilanadi', () {
    fakeAsync((async) {
      final r = _Rig(
        async,
        prefs: prefs,
        session: _seller([_order('a', due: _min * 10)]),
      );
      r.live.failUpdate = LiveError.other;
      r.session.put(_seller([_order('a', due: _min * 10), _order('b', due: _min * 20)]));
      r.settle();
      expect(r.live.log, ['show deadline:a', 'update-failed deadline:a']);
      expect(prefs.sellerLiveDone('u-1').keys, isNot(contains('a')));
      expect(r.live.open.containsKey('deadline:b'), isFalse, reason: 'the next one is not opened instead');
      r.live.failUpdate = null;
      r.session.put(_seller([_order('a', due: _min * 10), _order('b', due: _min * 20), _order('c', due: _min * 30)]));
      r.settle();
      expect(r.live.log.last, 'update deadline:a');
      r.dispose();
    });
  });

  test('yangi muddat bilan qayta biriktirilgan buyurtma — orol yana ochiladi', () {
    fakeAsync((async) {
      final r = _Rig(
        async,
        prefs: prefs,
        session: _seller([_order('a', due: _min * 10)]),
      );
      r.session.put(_seller(const []));
      r.settle();
      expect(r.live.log, ['show deadline:a', 'end deadline:a']);
      r.session.put(_seller([_order('a', due: _min * 40)]));
      r.settle();
      expect(r.live.log, ['show deadline:a', 'end deadline:a', 'show deadline:a']);
      r.dispose();
    });
  });

  test('til almashsa — orol yangi tilda qayta yaratiladi', () {
    fakeAsync((async) {
      final r = _Rig(
        async,
        prefs: prefs,
        session: _seller([_order('a', due: _min * 10)]),
      );
      (r.c.read(localeProvider.notifier) as _Locale).put(const Locale('ru'));
      r.settle();
      expect(r.live.log, ['show deadline:a', 'end deadline:a', 'show deadline:a']);
      expect(r.live.ended['deadline:a'], isNull, reason: 'yakuniy holatsiz, darhol');
      expect(r.live.shownHeaders.last.headline, isNot(r.live.shownHeaders.first.headline));
      expect(r.live.contentOf(LiveKind.deadline, 'a')!.title, 'Ответьте на заказ');
      r.dispose();
    });
  });

  test('mijoz: hech qanday chaqiruv yo\'q, kabinet va oyna ushlanmaydi', () {
    fakeAsync((async) {
      final live = _Live()..open['deadline:x'] = const LiveContent(phase: 'waiting', title: 'T');
      final r = _Rig(async, prefs: prefs, live: live, session: _client);
      expect(r.live.log, isEmpty);
      expect(r.live.open.keys, ['deadline:x']);
      expect(r.api.calls, isEmpty);
      expect(r.c.read(sessionCabinetProvider.exists), isFalse);
      expect(r.c.read(newOrderAlertProvider.exists), isFalse);
      r.emit(_assigned('p1'));
      expect(r.live.log, isEmpty);
      r.dispose();
    });
  });

  test('tasdiqlanmagan yoki buyurtma qabul qila olmaydigan advokat: ko\'rsatilmaydi, qolgani yopiladi', () {
    for (final session in [
      _seller([_order('a', due: _min * 10)], role: 'yurist', limited: true),
      _seller([_order('a', due: _min * 10)], accept: false),
    ]) {
      fakeAsync((async) {
        final live = _Live()
          ..open['deadline:old'] = const LiveContent(phase: 'waiting', title: 'T')
          ..open['urgent:r1'] = const LiveContent(phase: 'searching', title: 'T');
        final r = _Rig(async, prefs: prefs, live: live, session: session);
        expect(r.live.log, ['end deadline:old']);
        expect(r.live.open.keys, ['urgent:r1']);
        expect(r.c.read(sessionCabinetProvider.exists), isFalse);
        expect(r.api.calls, isEmpty);
        r.emit(_assigned('p1'));
        expect(r.live.log, ['end deadline:old']);
        r.dispose();
      });
    }
  });

  test('ishga tushganda keraksiz Live Activity yopiladi, keraklisi davom ettiriladi', () {
    fakeAsync((async) {
      final live = _Live()
        ..open['deadline:old'] = const LiveContent(phase: 'waiting', title: 'T')
        ..open['deadline:a'] = const LiveContent(phase: 'waiting', title: 'T')
        ..open['urgent:r1'] = const LiveContent(phase: 'searching', title: 'T');
      final r = _Rig(
        async,
        prefs: prefs,
        live: live,
        session: _seller([_order('a', due: _min * 10)]),
      );
      expect(r.live.log, ['end deadline:old', 'show deadline:a']);
      expect(r.live.open.keys, unorderedEquals(['deadline:a', 'urgent:r1']));
      r.dispose();
    });
  });

  test('kabinet hali yuklanmagan: ochig\'iga tegilmaydi, yuklangach yangilanadi', () {
    fakeAsync((async) {
      final live = _Live()..open['deadline:a'] = const LiveContent(phase: 'waiting', title: 'T');
      final r = _Rig(
        async,
        prefs: prefs,
        live: live,
        session: SessionState(
          status: AuthStatus.signedIn,
          user: AppUser.fromJson(const {'id': 'u-1', 'role': 'advokat'}),
        ),
      );
      expect(r.live.log, isEmpty);
      r.session.put(_seller([_order('a', due: _min * 10)]));
      r.settle();
      expect(r.live.log, ['show deadline:a']);
      r.dispose();
    });
  });

  test('chiqilganda yoki cheklanganda kuzatilgan Live Activity yopiladi', () {
    fakeAsync((async) {
      final r = _Rig(
        async,
        prefs: prefs,
        session: _seller([_order('a', due: _min * 10)]),
      );
      r.session.put(const SessionState(status: AuthStatus.signedOut));
      r.settle();
      expect(r.live.log, ['show deadline:a', 'end deadline:a']);
      expect(r.live.ended['deadline:a'], isNull);
      expect(r.c.read(sellerDeadlineLiveActivityProvider), isNull);
      r.dispose();
    });
    fakeAsync((async) {
      final r = _Rig(
        async,
        prefs: prefs,
        session: _seller([_order('b', due: _min * 10)]),
      );
      r.session.put(_seller([_order('b', due: _min * 10)], limited: true));
      r.settle();
      expect(r.live.log, ['show deadline:b', 'end deadline:b']);
      r.dispose();
    });
  });
}
