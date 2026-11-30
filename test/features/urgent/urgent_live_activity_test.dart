import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/live_activity/live_activity_service.dart';
import 'package:tezkor_himoya_app/core/live_activity/live_content.dart';
import 'package:tezkor_himoya_app/core/network/api_client.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/network/json_read.dart';
import 'package:tezkor_himoya_app/core/network/ws_client.dart';
import 'package:tezkor_himoya_app/core/providers.dart';
import 'package:tezkor_himoya_app/core/realtime/user_socket.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/session/app_user.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/utils/date_format.dart';
import 'package:tezkor_himoya_app/features/urgent/data/models/urgent_request.dart';
import 'package:tezkor_himoya_app/features/urgent/data/urgent_api.dart';
import 'package:tezkor_himoya_app/features/urgent/data/urgent_repository.dart';
import 'package:tezkor_himoya_app/features/urgent/logic/my_urgent_requests_controller.dart';
import 'package:tezkor_himoya_app/features/urgent/logic/urgent_live_activity.dart';
import 'package:tezkor_himoya_app/features/urgent/logic/urgent_live_content.dart';
import 'package:tezkor_himoya_app/features/urgent/ui/urgent_request_detail_screen.dart';

import '../../helpers/app_harness.dart';
import '../../helpers/fake_live_activity.dart';
import '../../helpers/real_timers.dart';

final l = lookupAppLocalizations(const Locale('uz'));

/// `/ws/users/me` o'rniga: test hodisalarni o'zi yuboradi.
class _Socket implements UserSocket {
  @override
  void setForeground(bool foreground) {}

  final _events = StreamController<Map<String, dynamic>>.broadcast();
  final _reconnects = StreamController<void>.broadcast();

  void emit(String event) => _events.add({'event': event});
  void reconnect() => _reconnects.add(null);

  /// Kuzatuvchi socketga obuna bo'lganmi.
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

/// Tarmoqsiz API: `/me` qatorlari va `GET /{id}` javoblari testdan.
class _Api implements UrgentApi {
  final rows = <String, Map<String, dynamic>>{};

  /// `GET /{id}` (yo'q — 404).
  final single = <String, Map<String, dynamic>>{};
  ApiError? mineError;
  int mineCalls = 0;
  final singleCalls = <String>[];

  @override
  Future<dynamic> mine() async {
    mineCalls++;
    final e = mineError;
    if (e != null) throw e;
    return {'items': rows.values.toList()};
  }

  @override
  Future<dynamic> request(String id) async {
    singleCalls.add(id);
    final r = single[id];
    if (r == null) throw ApiError(404);
    return r;
  }

  @override
  Future<dynamic> catalog() => throw UnimplementedError();
  @override
  Future<dynamic> cancel(String id, String reason) => throw UnimplementedError();
  @override
  Future<dynamic> rate(String id, Map<String, dynamic> body) => throw UnimplementedError();
  @override
  Future<dynamic> joinToken(String roomId, String callId) => throw UnimplementedError();
  @override
  Future<DownloadedFile> download(String path, {Map<String, dynamic>? query}) => throw UnimplementedError();
}

/// Ekran qulfida qolish muddatini ham yozadi; [accept] false — qurilma
/// Live Activity'ni qo'llamaydi (Android, sozlamada o'chiq).
class _Live extends FakeLiveActivityService {
  final dismissed = <String, Duration>{};

  /// Oxirgi yuborilgan "muddat o'tdi" vaqti.
  final staleAts = <String, DateTime?>{};

  /// Har yangi ochilishdagi sarlavha (qayta yaratilgani ham).
  final created = <String, LiveHeader>{};
  bool accept = true;

  @override
  Future<bool> show(
    LiveHeader header,
    LiveContent content, {
    LiveAlert? alert,
    DateTime? staleAt,
    double relevance = 0,
  }) async {
    if (!accept) return false;
    final k = FakeLiveActivityService.key(header.kind, header.refId);
    final fresh = !open.containsKey(k);
    final ok = await super.show(header, content, alert: alert, staleAt: staleAt, relevance: relevance);
    if (ok) {
      staleAts[k] = staleAt;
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
    if (ok) staleAts[FakeLiveActivityService.key(kind, refId)] = staleAt;
    return ok;
  }

  @override
  Future<void> end(LiveKind kind, String refId, {LiveContent? last, Duration dismissAfter = Duration.zero}) {
    dismissed[FakeLiveActivityService.key(kind, refId)] = dismissAfter;
    return super.end(kind, refId, last: last, dismissAfter: dismissAfter);
  }
}

class _Session extends SessionController {
  _Session(this.initial);

  final SessionState initial;

  @override
  SessionState build() => initial;

  void become(SessionState s) => state = s;
}

class _Uz extends LocaleController {
  @override
  Locale build() => const Locale('uz');

  /// Til almashdi (sozlamalar o'rniga).
  void use(Locale locale) => state = locale;
}

/// `/me` ro'yxati testdan ([set] — socket hodisasidan keyingi yangilanish o'rniga).
class _Rows extends MyUrgentRequestsController {
  _Rows(this.initial);

  final List<Map<String, dynamic>> initial;

  @override
  Future<List<UrgentRequest>> build() async => [for (final r in initial) UrgentRequest.fromJson(r)];

  void set(List<Map<String, dynamic>> rows) => state = AsyncData([for (final r in rows) UrgentRequest.fromJson(r)]);
}

SessionState _signedIn(String role) =>
    SessionState(status: AuthStatus.signedIn, user: AppUser.fromJson({'id': 'u-$role', 'role': role, 'name': 'Aziz'}));

typedef _Env = ({ProviderContainer c, _Api api, _Live live, _Socket socket, UrgentLiveActivity tracker});

_Env _env({String role = 'client', DateTime Function()? now, bool Function()? foreground}) {
  final api = _Api();
  final live = _Live();
  final socket = _Socket();
  final c = ProviderContainer(
    retry: (_, _) => null,
    overrides: [
      urgentRepositoryProvider.overrideWithValue(UrgentRepository(api)),
      liveActivityProvider.overrideWithValue(live),
      userSocketProvider.overrideWithValue(socket),
      sessionProvider.overrideWith(() => _Session(_signedIn(role))),
      localeProvider.overrideWith(_Uz.new),
      if (now != null || foreground != null)
        urgentLiveActivityProvider.overrideWith(() => UrgentLiveActivity(now: now, foreground: foreground)),
    ],
  );
  addTearDown(c.dispose);
  return (c: c, api: api, live: live, socket: socket, tracker: c.read(urgentLiveActivityProvider.notifier));
}

Map<String, dynamic> _rec(
  String id,
  String status, {
  String? lawyer,
  Map<String, dynamic> payload = const {},
  Map<String, dynamic> top = const {},
}) => {
  'id': id,
  'service_kind': 'video_consultation',
  'status': status,
  'created_at': '2026-11-15T09:00:00Z',
  if (lawyer != null) 'assigned_lawyer': {'id': 'u-adv', 'name': lawyer},
  ...top,
  'payload': {'need': 'Hibsga olishdi, yordam kerak', ...payload},
};

UrgentRequest _req(String id, String status, {String? lawyer}) =>
    UrgentRequest.fromJson(_rec(id, status, lawyer: lawyer));

/// Debounce (300 ms) va so'rovlar tugashini kutadi — jarayon sekinlashganda ham
/// ([waitTimers]).
Future<void> _settle([int ms = 360]) => waitTimers(Duration(milliseconds: ms));

LiveContent? _shown(_Env e, String id) => e.live.contentOf(LiveKind.urgent, id);

Iterable<String> _ends(_Env e) => e.live.log.where((x) => x.startsWith('end '));

void main() {
  test('track: shows the request with its header and no alert; listens to the socket', () async {
    final e = _env();
    await e.tracker.track(_req('r1', 'open_pool'));

    expect(e.live.log, ['show urgent:r1']);
    final h = e.live.headers['urgent:r1']!;
    expect(h.kind, LiveKind.urgent);
    expect(h.route, Routes.urgentRequest('r1'));
    expect(h.headline, l.urgentLiveHeadline);
    expect(h.appName, l.commonAppName);
    expect(h.steps, hasLength(4));
    expect(_shown(e, 'r1')!.phase, UrgentLivePhase.searching);
    expect(e.live.alerts, isEmpty);
    expect(e.c.read(urgentLiveActivityProvider), {'r1'});
    expect(e.tracker.isTracked('r1'), isTrue);
    expect(e.socket.listening, isTrue);
  });

  test('urgent socket events are debounced into one refetch; a forward move updates with an alert', () async {
    final e = _env();
    await e.tracker.track(_req('r1', 'open_pool'));
    e.api.rows['r1'] = _rec('r1', 'claimed', lawyer: 'Dilshod Rahimov');

    e.socket.emit('notification.created');
    await _settle();
    expect(e.api.mineCalls, 0, reason: 'boshqa hodisalar e\'tiborsiz');

    e.socket.emit('urgent_advokat.claimed');
    e.socket.emit('urgent_advokat.updated');
    e.socket.emit(MyUrgentRequestsController.assistEvent);
    await _settle();

    expect(e.api.mineCalls, 1);
    expect(e.api.singleCalls, isEmpty);
    expect(e.live.log, ['show urgent:r1', 'update urgent:r1']);
    final c = _shown(e, 'r1')!;
    expect(c.phase, UrgentLivePhase.assigned);
    expect(c.person, 'Dilshod Rahimov');
    final a = e.live.alerts['urgent:r1']!;
    expect(a.title, l.urgentLiveAssigned);
    expect(a.body, l.urgentLiveContactSoon('Dilshod Rahimov'));
  });

  test('no alert on repeats or backward moves; the next forward move alerts again', () async {
    final e = _env();
    await e.tracker.track(_req('r1', 'claimed', lawyer: 'Dilshod Rahimov'));
    expect(e.live.alerts, isEmpty, reason: 'birinchi ko\'rsatish');

    e.api.rows['r1'] = _rec('r1', 'claimed', lawyer: 'Dilshod Rahimov');
    e.socket.emit('urgent_advokat.updated');
    await _settle();
    expect(e.live.alerts, isEmpty, reason: 'takror');

    // Advokat so'rovni navbatga qaytardi.
    e.api.rows['r1'] = _rec('r1', 'open_pool');
    e.socket.emit('urgent_advokat.updated');
    await _settle();
    expect(_shown(e, 'r1')!.phase, UrgentLivePhase.searching);
    expect(e.live.alerts, isEmpty, reason: 'orqaga');

    e.api.rows['r1'] = _rec('r1', 'in_progress', lawyer: 'Dilshod Rahimov');
    e.socket.emit('urgent_advokat.updated');
    await _settle();
    expect(e.live.alerts['urgent:r1']!.title, l.urgentLiveInProgress);
  });

  test('completed: alert, then end with the final state kept for 10 minutes; tracking stops', () async {
    final e = _env();
    await e.tracker.track(_req('r1', 'in_progress', lawyer: 'Dilshod Rahimov'));
    e.api.rows['r1'] = _rec('r1', 'completed', lawyer: 'Dilshod Rahimov');
    e.socket.emit('urgent_advokat.completed');
    await _settle();

    expect(e.live.log, ['show urgent:r1', 'update urgent:r1', 'end urgent:r1']);
    expect(e.live.alerts['urgent:r1']!.title, l.urgentLiveDone);
    expect(e.live.alerts['urgent:r1']!.body, l.urgentLiveRateHint);
    expect(e.live.ended['urgent:r1']!.phase, UrgentLivePhase.done);
    expect(e.live.dismissed['urgent:r1'], UrgentLiveActivity.doneDismiss);
    expect(e.c.read(urgentLiveActivityProvider), isEmpty);
    expect(e.socket.listening, isFalse);

    // Endi so'rov yuborilmaydi; eski (faol) ma'lumot uni qayta ochmaydi.
    e.socket.emit('urgent_advokat.updated');
    await _settle();
    expect(e.api.mineCalls, 1);
    await e.tracker.track(_req('r1', 'in_progress'));
    expect(e.live.log.last, 'end urgent:r1');
    expect(e.tracker.isTracked('r1'), isFalse);
  });

  test('cancelled: no alert, ended with the final state for 2 minutes', () async {
    final e = _env();
    await e.tracker.track(_req('r1', 'claimed', lawyer: 'Dilshod Rahimov'));
    e.api.rows['r1'] = _rec('r1', 'cancelled');
    e.socket.emit('urgent_advokat.cancelled');
    await _settle();

    expect(e.live.log, ['show urgent:r1', 'end urgent:r1']);
    expect(e.live.alerts, isEmpty);
    expect(e.live.ended['urgent:r1']!.title, l.urgentLiveCancelled);
    expect(e.live.dismissed['urgent:r1'], UrgentLiveActivity.cancelledDismiss);
  });

  test('track() with a final request ends it at once, and only once', () async {
    final e = _env();
    await e.tracker.track(_req('r1', 'open_pool'));
    await e.tracker.track(_req('r1', 'expired'));

    expect(e.live.log, ['show urgent:r1', 'end urgent:r1']);
    expect(e.live.ended['urgent:r1']!.title, l.urgentLiveExpired);
    expect(e.live.dismissed['urgent:r1'], UrgentLiveActivity.cancelledDismiss);
    expect(e.tracker.isTracked('r1'), isFalse);

    await e.tracker.track(_req('r1', 'expired'));
    expect(_ends(e), hasLength(1));
  });

  test('reconnect refetches; a request missing from /me is read with GET /{id}', () async {
    final e = _env();
    await e.tracker.track(_req('r1', 'open_pool'));
    e.api.single['r1'] = _rec('r1', 'claimed', lawyer: 'Dilshod Rahimov');

    e.socket.reconnect();
    await _settle(30);

    expect(e.api.mineCalls, 1);
    expect(e.api.singleCalls, ['r1']);
    expect(_shown(e, 'r1')!.phase, UrgentLivePhase.assigned);
  });

  test('network errors keep tracking; a request gone from /me and GET (404) is ended at once', () async {
    final e = _env();
    await e.tracker.track(_req('r1', 'open_pool'));
    await e.tracker.track(_req('r2', 'open_pool'));

    e.api.mineError = ApiError.network();
    e.socket.emit('urgent_advokat.updated');
    await _settle();
    expect(e.c.read(urgentLiveActivityProvider), {'r1', 'r2'});
    expect(_ends(e), isEmpty);

    e.api.mineError = null;
    e.api.single['r2'] = _rec('r2', 'claimed');
    e.socket.emit('urgent_advokat.updated');
    await _settle();

    expect(e.live.ended.containsKey('urgent:r1'), isTrue);
    expect(e.live.ended['urgent:r1'], isNull);
    expect(e.live.dismissed['urgent:r1'], Duration.zero);
    expect(_shown(e, 'r2')!.phase, UrgentLivePhase.assigned);
    expect(e.c.read(urgentLiveActivityProvider), {'r2'});
  });

  test('a Live Activity swiped away from the lock screen is not re-opened by socket updates', () async {
    final e = _env();
    await e.tracker.track(_req('r1', 'open_pool'));
    e.live.open.remove('urgent:r1');
    e.api.rows['r1'] = _rec('r1', 'claimed');
    e.socket.emit('urgent_advokat.claimed');
    await _settle();

    expect(e.live.log, ['show urgent:r1']);
    expect(e.tracker.isTracked('r1'), isFalse);
    expect(e.socket.listening, isFalse);
  });

  test('the on-duty mark from the create answer sticks across refreshes', () async {
    final e = _env();
    await e.tracker.track(_req('r1', 'open_pool'), onDuty: true);
    expect(_shown(e, 'r1')!.phase, UrgentLivePhase.queued);

    // `/me` qatorida express belgisi yo'q.
    e.api.rows['r1'] = _rec('r1', 'open_pool');
    e.socket.emit('urgent_advokat.updated');
    await _settle();
    expect(e.live.log.last, 'update urgent:r1');
    expect(_shown(e, 'r1')!.phase, UrgentLivePhase.queued);
    expect(_shown(e, 'r1')!.title, l.urgentLiveQueued);
  });

  test('device without Live Activity: nothing is tracked and the socket is not used', () async {
    final e = _env();
    e.live.accept = false;
    await e.tracker.track(_req('r1', 'open_pool'));
    expect(e.tracker.isTracked('r1'), isFalse);
    expect(e.socket.listening, isFalse);
  });

  group('resume', () {
    test('picks up open urgent activities only, refreshes them, ends finished ones and keeps tracking', () async {
      final e = _env();
      // Oldingi ishga tushirishdan qolganlar.
      e.live.open['urgent:a'] = const LiveContent(phase: UrgentLivePhase.searching, title: 'old');
      e.live.open['urgent:b'] = const LiveContent(phase: UrgentLivePhase.live, title: 'old');
      e.live.open['call:c'] = const LiveContent(phase: 'live', title: 'call');
      e.api.rows['a'] = _rec('a', 'in_progress', lawyer: 'Dilshod Rahimov');
      e.api.rows['b'] = _rec('b', 'completed');

      await e.tracker.resume();

      expect(e.api.mineCalls, 1);
      expect(e.live.log, unorderedEquals(['update urgent:a', 'end urgent:b']));
      expect(_shown(e, 'a')!.phase, UrgentLivePhase.live);
      expect(e.live.ended['urgent:b']!.phase, UrgentLivePhase.done);
      expect(e.live.dismissed['urgent:b'], UrgentLiveActivity.doneDismiss);
      // Oldingi holat noma'lum — alert yo'q.
      expect(e.live.alerts, isEmpty);
      expect(e.live.open.containsKey('call:c'), isTrue);
      expect(e.c.read(urgentLiveActivityProvider), {'a'});

      // Kuzatish davom etadi: oldinga siljish — alert.
      e.api.rows['a'] = _rec('a', 'completed');
      e.socket.emit('urgent_advokat.completed');
      await _settle();
      expect(e.live.ended['urgent:a']!.phase, UrgentLivePhase.done);
      expect(e.live.alerts['urgent:a']!.title, l.urgentLiveDone);
    });

    test('drops tracked requests whose Live Activity is gone', () async {
      final e = _env();
      await e.tracker.track(_req('r1', 'open_pool'));
      e.live.open.remove('urgent:r1');

      await e.tracker.resume();
      expect(e.tracker.isTracked('r1'), isFalse);
      expect(e.socket.listening, isFalse);
      expect(e.api.mineCalls, 0);
    });

    test('does nothing for an advocate or lawyer', () async {
      final e = _env(role: 'advokat');
      e.live.open['urgent:a'] = const LiveContent(phase: UrgentLivePhase.searching, title: 'old');

      await e.tracker.resume();
      expect(e.live.log, isEmpty);
      expect(e.api.mineCalls, 0);
      expect(e.c.read(urgentLiveActivityProvider), isEmpty);
    });
  });

  testWidgets('detail screen with the real tracker: shows the active request, ends it when it turns final', (
    tester,
  ) async {
    final live = _Live();
    final rows = _Rows([_rec('r1', 'claimed', lawyer: 'Dilshod Rahimov')]);
    await tester.pumpWidget(
      appHarness(
        const UrgentRequestDetailScreen(requestId: 'r1'),
        overrides: [
          myUrgentRequestsProvider.overrideWith(() => rows),
          urgentRepositoryProvider.overrideWithValue(UrgentRepository(_Api())),
          liveActivityProvider.overrideWithValue(live),
          userSocketProvider.overrideWithValue(_Socket()),
          sessionProvider.overrideWith(() => _Session(_signedIn('client'))),
          localeProvider.overrideWith(_Uz.new),
        ],
      ),
    );
    await tester.pumpAndSettle();
    expect(live.log, ['show urgent:r1']);
    expect(live.contentOf(LiveKind.urgent, 'r1')!.phase, UrgentLivePhase.assigned);

    // Ro'yxat yangilandi: so'rov bekor qilingan.
    rows.set([_rec('r1', 'cancelled')]);
    await tester.pumpAndSettle();
    expect(live.log, ['show urgent:r1', 'end urgent:r1']);
    expect(live.ended['urgent:r1']!.phase, UrgentLivePhase.cancelled);
    expect(tester.takeException(), isNull);
  });

  test('sign-out (or another account): tracking resets and the socket is released', () async {
    final e = _env();
    await e.tracker.track(_req('r1', 'open_pool'));
    expect(e.socket.listening, isTrue);

    (e.c.read(sessionProvider.notifier) as _Session).become(const SessionState(status: AuthStatus.signedOut));
    await Future<void>.delayed(Duration.zero);

    expect(e.c.read(urgentLiveActivityProvider), isEmpty);
    expect(e.socket.listening, isFalse);
    e.socket.emit('urgent_advokat.updated');
    await _settle();
    expect(e.api.mineCalls, 0);
  });

  group('meeting time (2026-11-21)', () {
    String iso(DateTime d) => d.toUtc().toIso8601String();
    Map<String, dynamic> scheduled(String id, DateTime at) =>
        _rec(id, 'scheduled', lawyer: 'Dilshod Rahimov', top: {'scheduled_at': iso(at)});

    test('header: "Uchrashuv vaqti keldi" stale text; «Kirish» only for a scheduled meeting', () {
      final plain = urgentLiveHeader(l, 'r1');
      expect(plain.staleText, l.urgentLiveTimeCame);
      expect(plain.actions, isEmpty);
      final enter = urgentLiveHeader(l, 'r1', enter: true);
      expect(enter.actions.single.label, l.urgentLiveEnter);
      expect(enter.actions.single.route, Routes.urgentRequest('r1'));
      expect(enter.toMap()['actions'], hasLength(1), reason: 'sahifa Live Activity ro\'yxatida');
      expect(urgentLiveEnters(UrgentLivePhase.scheduled), isTrue);
      for (final p in [UrgentLivePhase.searching, UrgentLivePhase.assigned, UrgentLivePhase.live]) {
        expect(urgentLiveEnters(p), isFalse, reason: p);
      }
    });

    test('staleAt is the meeting time — also when it has already come (the island then says so itself)', () {
      final at = DateTime.now().add(const Duration(minutes: 30));
      final r = UrgentRequest.fromJson(scheduled('r1', at));
      final c = urgentLiveContent(l, r);
      expect(urgentLiveStaleAt(r, c)!.isAtSameMomentAs(at), isTrue);

      final past = DateTime.now().subtract(const Duration(minutes: 2));
      final r2 = UrgentRequest.fromJson(scheduled('r1', past));
      final c2 = urgentLiveContent(l, r2);
      expect(c2.endsAt, isNull);
      expect(urgentLiveStaleAt(r2, c2)!.isAtSameMomentAs(past), isTrue);

      final claimed = _req('r1', 'claimed');
      expect(urgentLiveStaleAt(claimed, urgentLiveContent(l, claimed)), isNull);
    });

    test(
      'iOS 26+: a meeting hours away — the visible island gives way to one the system opens 10 minutes before',
      () async {
        final e = _env();
        await e.tracker.track(_req('r1', 'claimed', lawyer: 'Dilshod Rahimov'));
        final at = DateTime.now().add(const Duration(hours: 3));
        e.api.rows['r1'] = scheduled('r1', at);
        e.socket.emit('urgent_advokat.scheduled');
        await _settle();

        expect(e.live.log, ['show urgent:r1', 'end urgent:r1', 'schedule urgent:r1']);
        final s = e.live.scheduled['urgent:r1']!;
        expect(s.startAt.isAtSameMomentAs(at.subtract(UrgentLiveActivity.scheduleLead)), isTrue);
        expect(s.staleAt!.isAtSameMomentAs(at), isTrue);
        expect(s.alert.title, l.urgentLiveSoon(10));
        expect(s.alert.body, 'Dilshod Rahimov');
        expect(s.header.staleText, l.urgentLiveTimeCame);
        expect(s.header.actions.single.label, l.urgentLiveEnter);
        expect(s.content.phase, UrgentLivePhase.scheduled);
        expect(e.live.pendingKeys, {'urgent:r1'});
        expect(e.tracker.isTracked('r1'), isTrue);

        // O'sha vaqt — qayta rejalashtirilmaydi.
        e.socket.emit('urgent_advokat.updated');
        await _settle();
        expect(e.live.log, hasLength(3));

        // Uchrashuv bir soat ichiga ko'chdi — rejasi o'rniga darhol ochiladi.
        final soon = DateTime.now().add(const Duration(minutes: 20));
        e.api.rows['r1'] = scheduled('r1', soon);
        e.socket.emit('urgent_advokat.updated');
        await _settle();
        expect(e.live.log.last, 'show urgent:r1');
        expect(e.live.pendingKeys, isEmpty);
        expect(_shown(e, 'r1')!.endsAt!.isAtSameMomentAs(soon), isTrue);
        expect(e.live.staleAts['urgent:r1']!.isAtSameMomentAs(soon), isTrue);
      },
    );

    test(
      'below iOS 26: no scheduling — the countdown right away, recreated with «Kirish» and the stale time',
      () async {
        final e = _env();
        e.live.canSchedule = false;
        await e.tracker.track(_req('r1', 'claimed', lawyer: 'Dilshod Rahimov'));
        final at = DateTime.now().add(const Duration(hours: 3));
        e.api.rows['r1'] = scheduled('r1', at);
        e.socket.emit('urgent_advokat.scheduled');
        await _settle();

        expect(e.live.log, ['show urgent:r1', 'end urgent:r1', 'show urgent:r1']);
        expect(e.live.scheduled, isEmpty);
        expect(e.live.created['urgent:r1']!.actions.single.label, l.urgentLiveEnter);
        expect(e.live.staleAts['urgent:r1']!.isAtSameMomentAs(at), isTrue);
        expect(_shown(e, 'r1')!.endsAt!.isAtSameMomentAs(at), isTrue);
        // Bir lahzalik o'tish ("belgilandi") — alert bilan.
        expect(e.live.alerts['urgent:r1']!.title, contains(formatTime(at)));
      },
    );

    test('a meeting within the hour (iOS 26+ too): no scheduling, the countdown right away', () async {
      final e = _env();
      await e.tracker.track(_req('r1', 'claimed', lawyer: 'Dilshod Rahimov'));
      final at = DateTime.now().add(const Duration(minutes: 30));
      e.api.rows['r1'] = scheduled('r1', at);
      e.socket.emit('urgent_advokat.scheduled');
      await _settle();
      expect(e.live.log, ['show urgent:r1', 'end urgent:r1', 'show urgent:r1']);
      expect(e.live.scheduled, isEmpty);
      expect(e.live.staleAts['urgent:r1']!.isAtSameMomentAs(at), isTrue);
    });

    test(
      'in the background the scheduled move is an update (stale time set); «Kirish» comes when the app returns',
      () async {
        var visible = true;
        final e = _env(foreground: () => visible);
        await e.tracker.track(_req('r1', 'claimed', lawyer: 'Dilshod Rahimov'));
        visible = false;
        final at = DateTime.now().add(const Duration(minutes: 30));
        e.api.rows['r1'] = scheduled('r1', at);
        e.socket.emit('urgent_advokat.scheduled');
        await _settle();
        expect(e.live.log, ['show urgent:r1', 'update urgent:r1']);
        expect(e.live.staleAts['urgent:r1']!.isAtSameMomentAs(at), isTrue);
        expect(e.live.created['urgent:r1']!.actions, isEmpty);

        visible = true;
        await e.tracker.resume();
        expect(e.live.log.skip(2), ['end urgent:r1', 'show urgent:r1']);
        expect(e.live.created['urgent:r1']!.actions.single.label, l.urgentLiveEnter);
      },
    );

    test('in the background far meetings are not scheduled (iOS asks for the foreground)', () async {
      var visible = false;
      final e = _env(foreground: () => visible);
      await e.tracker.track(_req('r1', 'claimed', lawyer: 'Dilshod Rahimov'));
      e.api.rows['r1'] = scheduled('r1', DateTime.now().add(const Duration(hours: 5)));
      e.socket.emit('urgent_advokat.scheduled');
      await _settle();
      expect(e.live.log, ['show urgent:r1', 'update urgent:r1']);
      expect(e.live.scheduled, isEmpty);

      visible = true;
      await e.tracker.resume();
      expect(e.live.log.skip(2), ['end urgent:r1', 'schedule urgent:r1']);
    });

    test('a header change does not bring back a swiped-away island', () async {
      final e = _env();
      await e.tracker.track(_req('r1', 'claimed', lawyer: 'Dilshod Rahimov'));
      e.live.open.remove('urgent:r1');
      e.api.rows['r1'] = scheduled('r1', DateTime.now().add(const Duration(minutes: 30)));
      e.socket.emit('urgent_advokat.scheduled');
      await _settle();
      expect(e.live.log, ['show urgent:r1']);
      expect(e.tracker.isTracked('r1'), isFalse);
    });

    test('a planned island started by the system and swiped away is not brought back', () async {
      final e = _env();
      await e.tracker.track(_req('r1', 'claimed', lawyer: 'Dilshod Rahimov'));
      e.api.rows['r1'] = scheduled('r1', DateTime.now().add(const Duration(hours: 3)));
      e.socket.emit('urgent_advokat.scheduled');
      await _settle();
      // Tizim uni vaqtida ochdi, foydalanuvchi esa surib yopdi.
      e.live.startScheduled(LiveKind.urgent, 'r1');
      e.live.open.remove('urgent:r1');
      e.api.rows['r1'] = scheduled('r1', DateTime.now().add(const Duration(minutes: 20)));
      e.socket.emit('urgent_advokat.updated');
      await _settle();
      expect(e.live.log, ['show urgent:r1', 'end urgent:r1', 'schedule urgent:r1']);
      expect(e.tracker.isTracked('r1'), isFalse);
    });

    test('a planned island of a cancelled request is cancelled without an update', () async {
      final e = _env();
      await e.tracker.track(_req('r1', 'claimed', lawyer: 'Dilshod Rahimov'));
      e.api.rows['r1'] = scheduled('r1', DateTime.now().add(const Duration(hours: 3)));
      e.socket.emit('urgent_advokat.scheduled');
      await _settle();
      e.api.rows['r1'] = _rec('r1', 'cancelled');
      e.socket.emit('urgent_advokat.cancelled');
      await _settle();
      expect(e.live.log, ['show urgent:r1', 'end urgent:r1', 'schedule urgent:r1', 'end urgent:r1']);
      expect(e.live.pendingKeys, isEmpty);
      expect(e.tracker.isTracked('r1'), isFalse);
    });

    test('resume re-plans a planned island left from the previous run', () async {
      final e = _env();
      e.live.scheduled['urgent:a'] = FakeSchedule(
        header: urgentLiveHeader(l, 'a', enter: true),
        content: const LiveContent(phase: UrgentLivePhase.scheduled, title: 'old'),
        startAt: DateTime.now().add(const Duration(hours: 2)),
        alert: const LiveAlert(title: 'old', body: ''),
      );
      e.live.pendingKeys.add('urgent:a');
      final at = DateTime.now().add(const Duration(hours: 4));
      e.api.rows['a'] = scheduled('a', at);
      await e.tracker.resume();
      expect(e.live.log, ['end urgent:a', 'schedule urgent:a']);
      expect(e.live.scheduled['urgent:a']!.startAt.isAtSameMomentAs(at.subtract(const Duration(minutes: 10))), isTrue);
    });
  });

  group('done and the rating window (2026-11-21)', () {
    final t0 = DateTime.utc(2026, 11, 21, 10);
    Map<String, dynamic> completed(Map<String, dynamic> rating) =>
        _rec('r1', 'completed', lawyer: 'Dilshod Rahimov', top: {'rating': rating});

    Future<_Live> finish(Map<String, dynamic> rating) async {
      final e = _env(now: () => t0);
      await e.tracker.track(_req('r1', 'in_progress', lawyer: 'Dilshod Rahimov'));
      e.api.rows['r1'] = completed(rating);
      e.socket.emit('urgent_advokat.completed');
      await _settle();
      return e.live;
    }

    test('open rating window: the lock screen keeps it exactly until rating.deadline_at', () async {
      final until = t0.add(const Duration(minutes: 12));
      final live = await finish({'available': true, 'submitted': false, 'deadline_at': until.toIso8601String()});
      expect(live.log, ['show urgent:r1', 'update urgent:r1', 'end urgent:r1']);
      expect(live.dismissed['urgent:r1'], const Duration(minutes: 12));
      final last = live.ended['urgent:r1']!;
      expect(last.phase, UrgentLivePhase.done);
      expect(last.subtitle, l.urgentLiveRateBy(formatTime(until)));
      expect(last.endsAt, until);
      expect(live.alerts['urgent:r1']!.title, l.urgentLiveDone);
    });

    test('limits: at least a minute, at most 4 hours; rated or no window — 10 minutes', () async {
      var live = await finish({
        'available': true,
        'deadline_at': t0.add(const Duration(seconds: 10)).toIso8601String(),
      });
      expect(live.dismissed['urgent:r1'], UrgentLiveActivity.minRateDismiss);
      live = await finish({'available': true, 'deadline_at': t0.add(const Duration(hours: 9)).toIso8601String()});
      expect(live.dismissed['urgent:r1'], UrgentLiveActivity.maxRateDismiss);
      live = await finish({'available': false, 'submitted': true, 'value': 5});
      expect(live.dismissed['urgent:r1'], UrgentLiveActivity.doneDismiss);
      live = await finish({
        'available': true,
        'deadline_at': t0.subtract(const Duration(minutes: 1)).toIso8601String(),
      });
      expect(live.dismissed['urgent:r1'], UrgentLiveActivity.doneDismiss);
      expect(live.ended['urgent:r1']!.subtitle, l.urgentLiveRateHint);
    });
  });

  group('language switch (2026-11-21)', () {
    test('tracked islands are recreated in the new language', () async {
      final e = _env();
      await e.tracker.track(_req('r1', 'claimed', lawyer: 'Dilshod Rahimov'));
      (e.c.read(localeProvider.notifier) as _Uz).use(const Locale('ru'));
      await _settle(30);
      final ru = lookupAppLocalizations(const Locale('ru'));
      expect(e.live.log, ['show urgent:r1', 'end urgent:r1', 'show urgent:r1']);
      expect(e.live.created['urgent:r1']!.headline, ru.urgentLiveHeadline);
      expect(e.live.created['urgent:r1']!.staleText, ru.urgentLiveTimeCame);
      expect(_shown(e, 'r1')!.title, ru.urgentLiveAssigned);
      expect(e.api.mineCalls, 0, reason: 'tarmoqqa chiqmaydi');
    });

    test('a swiped-away island is not brought back by a language switch', () async {
      final e = _env();
      await e.tracker.track(_req('r1', 'claimed', lawyer: 'Dilshod Rahimov'));
      e.live.open.remove('urgent:r1');
      (e.c.read(localeProvider.notifier) as _Uz).use(const Locale('en'));
      await _settle(30);
      expect(e.live.log, ['show urgent:r1']);
      expect(e.tracker.isTracked('r1'), isFalse);
    });
  });
}
