import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:tezkor_himoya_app/core/live_activity/live_activity_service.dart';
import 'package:tezkor_himoya_app/core/live_activity/live_content.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';

import '../helpers/fake_live_activity.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('tezkor/live_activity_test');
  final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  final calls = <MethodCall>[];
  Object? Function(MethodCall call) reply = (_) => true;

  setUp(() {
    calls.clear();
    reply = (_) => true;
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      return reply(call);
    });
  });

  tearDown(() {
    messenger.setMockMethodCallHandler(channel, null);
  });

  /// Native → Dart chaqiruvi (`opened`, `enablement`).
  Future<void> fromNative(String method, [Object? args]) =>
      messenger.handlePlatformMessage(channel.name, channel.codec.encodeMethodCall(MethodCall(method, args)), (_) {});

  const header = LiveHeader(
    kind: LiveKind.urgent,
    refId: 'r1',
    appName: 'Tezkor Himoya',
    headline: 'Tezkor advokat',
    steps: ['A', 'B'],
    route: '/c/urgent/requests/r1',
  );

  group('existing behaviour', () {
    test('show sends attributes and state; dates go as epoch milliseconds', () async {
      final la = LiveActivityService(channel: channel, enabled: true);
      final started = DateTime.utc(2026, 11, 15, 9, 41);
      final ok = await la.show(
        header,
        LiveContent(phase: 'searching', title: 'T', startedAt: started, step: 0),
        staleAt: started.add(const Duration(minutes: 5)),
        relevance: 80,
      );
      expect(ok, isTrue);
      final args = calls.single.arguments as Map;
      expect(calls.single.method, 'sync');
      expect(args['create'], isTrue);
      expect((args['attributes'] as Map)['route'], '/c/urgent/requests/r1');
      expect((args['attributes'] as Map)['steps'], ['A', 'B']);
      expect((args['attributes'] as Map)['actions'], isEmpty);
      expect((args['state'] as Map)['startedAt'], started.millisecondsSinceEpoch);
      expect((args['state'] as Map)['endsAt'], isNull);
      expect((args['state'] as Map)['pausedAt'], isNull);
      expect((args['state'] as Map)['countLabel'], '');
      expect(args['staleAt'], started.add(const Duration(minutes: 5)).millisecondsSinceEpoch);
      expect(args['relevance'], 80);
    });

    test('update does not resend an identical state unless it carries an alert', () async {
      final la = LiveActivityService(channel: channel, enabled: true);
      const c = LiveContent(phase: 'searching', title: 'T');
      await la.show(header, c);
      await la.update(LiveKind.urgent, 'r1', c);
      expect(calls, hasLength(1));
      await la.update(
        LiveKind.urgent,
        'r1',
        c,
        alert: const LiveAlert(title: 'a', body: 'b'),
      );
      expect(calls, hasLength(2));
      expect((calls.last.arguments as Map)['create'], isFalse);
    });

    test('show always reaches native: a swiped-away activity can be opened again', () async {
      final la = LiveActivityService(channel: channel, enabled: true);
      const c = LiveContent(phase: 'searching', title: 'T');
      await la.show(header, c);
      await la.show(header, c);
      expect(calls, hasLength(2));
      expect((calls.last.arguments as Map)['create'], isTrue);
    });

    test('active() forgets states of activities that are gone', () async {
      final la = LiveActivityService(channel: channel, enabled: true);
      const c = LiveContent(phase: 'searching', title: 'T');
      await la.show(header, c);
      reply = (call) => call.method == 'active' ? <Object?>[] : true;
      expect(await la.active(), isEmpty);
      calls.clear();
      await la.update(LiveKind.urgent, 'r1', c);
      expect(calls.single.method, 'sync', reason: 'no longer deduped against a dismissed activity');
    });

    test('after end the same state is sent again (a new activity)', () async {
      final la = LiveActivityService(channel: channel, enabled: true);
      const c = LiveContent(phase: 'searching', title: 'T');
      await la.show(header, c);
      await la.end(LiveKind.urgent, 'r1', last: c, dismissAfter: const Duration(minutes: 2));
      expect(calls.last.method, 'end');
      expect((calls.last.arguments as Map)['dismissAfter'], 120);
      await la.show(header, c);
      expect(calls.last.method, 'sync');
    });

    test('a failed sync is not remembered', () async {
      final la = LiveActivityService(channel: channel, enabled: true);
      reply = (_) => false;
      const c = LiveContent(phase: 'searching', title: 'T');
      expect(await la.show(header, c), isFalse);
      reply = (_) => true;
      expect(await la.show(header, c), isTrue);
      expect(calls, hasLength(2));
    });

    test('active parses kinds and skips unknown rows', () async {
      final la = LiveActivityService(channel: channel, enabled: true);
      reply = (call) => [
        {'kind': 'support', 'refId': 's1'},
        {'kind': 'weird', 'refId': 'x'},
        {'kind': 'call', 'refId': ''},
      ];
      final list = await la.active();
      expect(list, hasLength(1));
      expect(list.single.kind, LiveKind.support);
      expect(list.single.refId, 's1');
    });

    test('platform errors are swallowed; disabled service never calls native', () async {
      reply = (_) => throw PlatformException(code: 'x');
      final la = LiveActivityService(channel: channel, enabled: true);
      expect(await la.show(header, const LiveContent(phase: 'p', title: 't')), isFalse);
      calls.clear();
      final off = LiveActivityService(channel: channel, enabled: false);
      expect(await off.show(header, const LiveContent(phase: 'p', title: 't')), isFalse);
      expect(off.lastError, LiveError.unsupported);
      await off.endAll();
      expect(
        await off.schedule(
          header,
          const LiveContent(phase: 'p', title: 't'),
          startAt: DateTime(2026),
          alert: const LiveAlert(title: 'a', body: 'b'),
        ),
        isFalse,
      );
      expect(calls, isEmpty);
    });

    test('a tap from native is delivered through takeOpened', () async {
      final la = LiveActivityService(channel: channel, enabled: true);
      reply = (call) =>
          call.method == 'takeOpened' ? {'kind': 'urgent', 'id': 'r1', 'route': '/c/urgent/requests/r1'} : null;
      final next = la.opened.first;
      await fromNative('opened');
      final open = await next;
      expect(open.kind, LiveKind.urgent);
      expect(open.refId, 'r1');
      expect(open.route, '/c/urgent/requests/r1');
    });
  });

  group('errors (2026-11-21)', () {
    test('the native reason is kept: visibility, denied, limit, gone', () async {
      final la = LiveActivityService(channel: channel, enabled: true);
      const c = LiveContent(phase: 'p', title: 't');
      for (final (code, error) in [
        ('visibility', LiveError.visibility),
        ('denied', LiveError.denied),
        ('limit', LiveError.limit),
        ('unsupported', LiveError.unsupported),
        ('something_new', LiveError.other),
      ]) {
        reply = (_) => {'ok': false, 'error': code};
        expect(await la.show(header, c), isFalse, reason: code);
        expect(la.lastError, error, reason: code);
        expect(la.errorOf(LiveKind.urgent, 'r1'), error, reason: code);
      }
      // Muvaffaqiyatli chaqiruv xatoni o'chiradi.
      reply = (_) => {'ok': true, 'state': 'active'};
      expect(await la.show(header, c), isTrue);
      expect(la.lastError, isNull);
      expect(la.errorOf(LiveKind.urgent, 'r1'), isNull);
    });

    test('an update of a swiped-away activity says "gone" and is not remembered', () async {
      final la = LiveActivityService(channel: channel, enabled: true);
      const c = LiveContent(phase: 'p', title: 't');
      reply = (_) => {'ok': false, 'error': 'gone'};
      expect(await la.update(LiveKind.urgent, 'r1', c), isFalse);
      expect(la.errorOf(LiveKind.urgent, 'r1'), LiveError.gone);
      await la.update(LiveKind.urgent, 'r1', c);
      expect(calls, hasLength(2), reason: 'a failed update is retried, not deduped');
    });

    test('errors are per activity; the old bool reply still works', () async {
      final la = LiveActivityService(channel: channel, enabled: true);
      const c = LiveContent(phase: 'p', title: 't');
      reply = (_) => false;
      await la.show(header, c);
      expect(la.errorOf(LiveKind.urgent, 'r1'), LiveError.other);
      reply = (_) => true;
      await la.show(const LiveHeader(kind: LiveKind.call, refId: 'c1', appName: 'a', headline: 'h'), c);
      expect(la.lastError, isNull);
      expect(la.errorOf(LiveKind.urgent, 'r1'), LiveError.other, reason: 'another activity does not clear it');
      expect(la.errorOf(LiveKind.call, 'c1'), isNull);
    });

    test('a channel error (no plugin, exception) is "other"', () async {
      final la = LiveActivityService(channel: channel, enabled: true);
      reply = (_) => throw PlatformException(code: 'boom');
      expect(await la.show(header, const LiveContent(phase: 'p', title: 't')), isFalse);
      expect(la.lastError, LiveError.other);
    });
  });

  group('dedupe includes staleAt and relevance', () {
    test('a new staleAt (call heartbeat) reaches native even with the same content', () async {
      final la = LiveActivityService(channel: channel, enabled: true);
      const c = LiveContent(phase: 'live', title: 'T');
      final t0 = DateTime.utc(2026, 11, 21, 10);
      await la.show(header, c, staleAt: t0);
      await la.update(LiveKind.urgent, 'r1', c, staleAt: t0);
      expect(calls, hasLength(1));
      await la.update(LiveKind.urgent, 'r1', c, staleAt: t0.add(const Duration(seconds: 90)));
      expect(calls, hasLength(2));
      expect((calls.last.arguments as Map)['staleAt'], t0.add(const Duration(seconds: 90)).millisecondsSinceEpoch);
      await la.update(LiveKind.urgent, 'r1', c, staleAt: t0.add(const Duration(seconds: 90)), relevance: 50);
      expect(calls, hasLength(3));
    });
  });

  group('schedule (iOS 26+)', () {
    const content = LiveContent(phase: DutyLivePhase.scheduled, title: 'Uchrashuv 14:30 da');
    const duty = LiveHeader(
      kind: LiveKind.duty,
      refId: 'd1',
      appName: 'Tezkor Himoya',
      headline: "Tezkor so'rov",
      staleText: 'Uchrashuv vaqti keldi',
    );
    final start = DateTime.utc(2026, 11, 21, 14, 20);

    test('sends start, alert, staleAt and the header; a pending result is ok', () async {
      final la = LiveActivityService(channel: channel, enabled: true);
      reply = (_) => {'ok': true, 'state': 'pending'};
      final ok = await la.schedule(
        duty,
        content,
        startAt: start,
        alert: const LiveAlert(title: 'Uchrashuv 10 daqiqadan keyin', body: 'YTH'),
        staleAt: start.add(const Duration(minutes: 10)),
        relevance: 90,
      );
      expect(ok, isTrue);
      expect(calls.single.method, 'schedule');
      final args = calls.single.arguments as Map;
      expect(args['startAt'], start.millisecondsSinceEpoch);
      expect(args['staleAt'], start.add(const Duration(minutes: 10)).millisecondsSinceEpoch);
      expect(args['relevance'], 90);
      expect(args['alert'], {'title': 'Uchrashuv 10 daqiqadan keyin', 'body': 'YTH'});
      expect((args['attributes'] as Map)['kind'], 'duty');
      expect((args['attributes'] as Map)['staleText'], 'Uchrashuv vaqti keldi');
      expect((args['state'] as Map)['phase'], 'scheduled');
    });

    test('below iOS 26 it is refused with "unsupported"', () async {
      final la = LiveActivityService(channel: channel, enabled: true);
      reply = (call) => call.method == 'scheduleSupported' ? false : {'ok': false, 'error': 'unsupported'};
      expect(await la.scheduleSupported(), isFalse);
      expect(
        await la.schedule(
          duty,
          content,
          startAt: start,
          alert: const LiveAlert(title: 'a', body: 'b'),
        ),
        isFalse,
      );
      expect(la.errorOf(LiveKind.duty, 'd1'), LiveError.unsupported);
    });

    test('scheduleSupported asks native', () async {
      final la = LiveActivityService(channel: channel, enabled: true);
      reply = (call) => call.method == 'scheduleSupported';
      expect(await la.scheduleSupported(), isTrue);
      expect(calls.single.method, 'scheduleSupported');
    });
  });

  group('active and pending', () {
    test('activities() returns states; active() includes the pending ones', () async {
      final la = LiveActivityService(channel: channel, enabled: true);
      reply = (_) => [
        {'kind': 'deadline', 'refId': 'o1', 'state': 'active'},
        {'kind': 'delivery', 'refId': 'w1', 'state': 'pending'},
        {'kind': 'call', 'refId': 'c1', 'state': 'stale'},
        {'kind': 'order', 'refId': 'o2'},
      ];
      expect(await la.activities(), const [
        LiveActivityInfo(kind: LiveKind.deadline, refId: 'o1', state: LiveActivityState.active),
        LiveActivityInfo(kind: LiveKind.delivery, refId: 'w1', state: LiveActivityState.pending),
        LiveActivityInfo(kind: LiveKind.call, refId: 'c1', state: LiveActivityState.stale),
        LiveActivityInfo(kind: LiveKind.order, refId: 'o2', state: LiveActivityState.active),
      ]);
      final active = await la.active();
      expect(active.map((a) => '${a.kind.name}:${a.refId}'), ['deadline:o1', 'delivery:w1', 'call:c1', 'order:o2']);
    });
  });

  group('enablement', () {
    test('native toggles reach Dart; switching on clears the "denied" reason', () async {
      final la = LiveActivityService(channel: channel, enabled: true);
      reply = (_) => {'ok': false, 'error': 'denied'};
      await la.show(header, const LiveContent(phase: 'p', title: 't'));
      expect(la.lastError, LiveError.denied);
      final got = <bool>[];
      la.enablementChanges.listen(got.add);
      await fromNative('enablement', false);
      await fromNative('enablement', true);
      await fromNative('enablement', 'junk');
      await pumpEventQueue();
      expect(got, [false, true]);
      expect(la.lastError, isNull);
      expect(la.errorOf(LiveKind.urgent, 'r1'), isNull);
    });
  });

  group('actions', () {
    test('only allowed pages, at most two, labels required', () async {
      final la = LiveActivityService(channel: channel, enabled: true);
      final h = LiveHeader(
        kind: LiveKind.deadline,
        refId: 'o1',
        appName: 'Tezkor Himoya',
        headline: 'Javob muddati',
        actions: [
          LiveAction(label: 'Javob berish', route: Routes.sellerOrder('o1')),
          const LiveAction(label: 'Baholash', route: '/c/orders/o1?focus=rate'),
          LiveAction(label: ' ', route: Routes.sellerOrder('o1')),
          LiveAction(label: "Ko'rish", route: Routes.sellerOffer('o1')),
          LiveAction(label: 'Uchinchi', route: Routes.sellerOrder('o2')),
        ],
      );
      await la.show(h, const LiveContent(phase: DeadlineLivePhase.waiting, title: 'T'));
      expect((calls.single.arguments as Map)['attributes']['actions'], [
        {'label': 'Javob berish', 'route': '/s/requests/orders/o1'},
        {'label': "Ko'rish", 'route': '/s/requests/offers/o1'},
      ]);
    });
  });

  group('new kinds and fields', () {
    test('kinds keep their native names; countLabel and pausedAt are sent', () async {
      expect(LiveKind.values.map((k) => k.name), [
        'urgent',
        'call',
        'deadline',
        'support',
        'order',
        'duty',
        'delivery',
      ]);
      final paused = DateTime.utc(2026, 11, 21, 12);
      final c = LiveContent(phase: 'waiting', title: 'T', count: 2, countLabel: '+2 buyurtma', pausedAt: paused);
      expect(c.toMap()['countLabel'], '+2 buyurtma');
      expect(c.toMap()['pausedAt'], paused.millisecondsSinceEpoch);
      expect(
        c == LiveContent(phase: 'waiting', title: 'T', count: 2, countLabel: '+2 buyurtma', pausedAt: paused),
        isTrue,
      );
      expect(c == const LiveContent(phase: 'waiting', title: 'T', count: 2, countLabel: '+3 buyurtma'), isFalse);
      expect(LiveError.parse('limit'), LiveError.limit);
      expect(LiveError.parse(null), isNull);
      expect(LiveActivityState.parse('pending'), LiveActivityState.pending);
      expect(LiveActivityState.parse('ended'), isNull);
    });
  });

  group('FakeLiveActivityService mirrors iOS rules', () {
    const c = LiveContent(phase: 'p', title: 't');

    test('defaults: opens, updates, ends — the log format is unchanged', () async {
      final f = FakeLiveActivityService();
      expect(await f.show(header, c), isTrue);
      expect(await f.update(LiveKind.urgent, 'r1', c), isTrue);
      await f.end(LiveKind.urgent, 'r1');
      expect(f.log, ['show urgent:r1', 'update urgent:r1', 'end urgent:r1']);
      expect(await f.update(LiveKind.urgent, 'r1', c), isFalse);
      expect(f.errorOf(LiveKind.urgent, 'r1'), LiveError.gone);
    });

    test('background: no new activity (visibility), an open one still updates', () async {
      final f = FakeLiveActivityService();
      await f.show(header, c);
      f.foreground = false;
      expect(
        await f.show(header, const LiveContent(phase: 'q', title: 't')),
        isTrue,
        reason: 'already open — update',
      );
      expect(
        await f.show(const LiveHeader(kind: LiveKind.deadline, refId: 'o1', appName: 'a', headline: 'h'), c),
        isFalse,
      );
      expect(f.lastError, LiveError.visibility);
      expect(f.open.keys, ['urgent:r1']);
    });

    test('failShow: denied / limit for new activities', () async {
      final f = FakeLiveActivityService()..failShow = LiveError.limit;
      expect(await f.show(header, c), isFalse);
      expect(f.errorOf(LiveKind.urgent, 'r1'), LiveError.limit);
      f.failShow = null;
      expect(await f.show(header, c), isTrue);
      expect(f.lastError, isNull);
    });

    test('schedule → pending (listed by active) → the system starts it; end cancels a pending one', () async {
      final f = FakeLiveActivityService();
      final at = DateTime.utc(2026, 11, 21, 14);
      expect(
        await f.schedule(
          header,
          c,
          startAt: at,
          alert: const LiveAlert(title: 'a', body: 'b'),
        ),
        isTrue,
      );
      expect(f.pendingKeys, {'urgent:r1'});
      expect(f.scheduled['urgent:r1']!.startAt, at);
      expect(await f.activities(), const [
        LiveActivityInfo(kind: LiveKind.urgent, refId: 'r1', state: LiveActivityState.pending),
      ]);
      expect((await f.active()).single.refId, 'r1');
      f.startScheduled(LiveKind.urgent, 'r1');
      expect(f.open['urgent:r1'], c);
      expect(f.alerts['urgent:r1']!.title, 'a');
      await f.schedule(
        const LiveHeader(kind: LiveKind.delivery, refId: 'w1', appName: 'a', headline: 'h'),
        c,
        startAt: at,
        alert: const LiveAlert(title: 'a', body: 'b'),
      );
      await f.end(LiveKind.delivery, 'w1');
      expect(f.pendingKeys, isEmpty);
      f.canSchedule = false;
      expect(await f.scheduleSupported(), isFalse);
      expect(
        await f.schedule(
          const LiveHeader(kind: LiveKind.delivery, refId: 'w2', appName: 'a', headline: 'h'),
          c,
          startAt: at,
          alert: const LiveAlert(title: 'a', body: 'b'),
        ),
        isFalse,
      );
      expect(f.lastError, LiveError.unsupported);
    });

    test('enablement changes are emitted', () async {
      final f = FakeLiveActivityService();
      final got = <bool>[];
      f.enablementChanges.listen(got.add);
      f.emitEnablement(false);
      f.emitEnablement(true);
      await pumpEventQueue();
      expect(got, [false, true]);
    });
  });
}
