import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:tezkor_himoya_app/core/launch/launch_key.dart';
import 'package:tezkor_himoya_app/core/launch/launch_request.dart';
import 'package:tezkor_himoya_app/core/launch/launch_service.dart';
import 'package:tezkor_himoya_app/core/launch/quick_actions_port.dart';
import 'package:tezkor_himoya_app/core/launch/quick_launch_items.dart';
import 'package:tezkor_himoya_app/core/live_activity/live_activity_service.dart';

class _FakeQuick implements QuickActionsPort {
  void Function(String type)? handler;
  final calls = <String>[];
  final sets = <List<QuickLaunchItem>>[];
  bool fail = false;

  @override
  Future<void> initialize(void Function(String type) onAction) async {
    handler = onAction;
    calls.add('init');
  }

  @override
  Future<void> setItems(List<QuickLaunchItem> items) async {
    calls.add('set');
    if (fail) throw PlatformException(code: 'quick_action_setshortcutitems_failure');
    sets.add(items);
  }

  @override
  Future<void> clear() async => calls.add('clear');
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  const launchChannel = MethodChannel('tezkor/launch_test');
  const liveChannel = MethodChannel('tezkor/live_activity_launch_test');

  final launchCalls = <String>[];
  final liveCalls = <String>[];
  late List<Object?> takes;
  late Object? liveOpened;

  setUp(() {
    launchCalls.clear();
    liveCalls.clear();
    takes = [];
    liveOpened = null;
    messenger.setMockMethodCallHandler(launchChannel, (call) async {
      launchCalls.add(call.method);
      if (call.method != 'take') return null;
      return takes.isEmpty ? null : takes.removeAt(0);
    });
    messenger.setMockMethodCallHandler(liveChannel, (call) async {
      liveCalls.add(call.method);
      if (call.method != 'takeOpened') return null;
      final v = liveOpened;
      liveOpened = null;
      return v;
    });
  });

  tearDown(() {
    messenger.setMockMethodCallHandler(launchChannel, null);
    messenger.setMockMethodCallHandler(liveChannel, null);
  });

  /// Native → Dart: `opened` (faqat signal).
  Future<void> nativeOpened(MethodChannel channel) async {
    await messenger.handlePlatformMessage(
      channel.name,
      const StandardMethodCodec().encodeMethodCall(const MethodCall('opened')),
      (_) {},
    );
  }

  LaunchService service({_FakeQuick? quick, bool enabled = true}) => LaunchService(
    live: LiveActivityService(channel: liveChannel, enabled: true),
    channel: launchChannel,
    quickActions: quick ?? _FakeQuick(),
    enabled: enabled,
  );

  test('native "opened" → Dart takes the payload and emits one request', () async {
    final s = service();
    final got = <LaunchRequest>[];
    s.requests.listen(got.add);
    takes = [
      {'to': 'sos', 'source': 'widget'},
    ];
    await nativeOpened(launchChannel);
    await pumpEventQueue();
    expect(launchCalls, ['take']);
    expect(got, [const LaunchRequest.open(LaunchKey.sos, source: LaunchSource.widget)]);
    // Bo'sh o'rin — hech narsa.
    await nativeOpened(launchChannel);
    await pumpEventQueue();
    expect(got, hasLength(1));
    s.dispose();
  });

  test('an App Intent question arrives with the request; a widget cannot carry one', () async {
    final s = service();
    final got = <LaunchRequest>[];
    s.requests.listen(got.add);
    takes = [
      {'to': 'ai', 'source': 'intent', 'q': ' Savol? '},
      {'to': 'ai', 'source': 'widget', 'q': 'yashirin'},
    ];
    await nativeOpened(launchChannel);
    await nativeOpened(launchChannel);
    await pumpEventQueue();
    expect(got.map((r) => r.question), ['Savol?', null]);
    s.dispose();
  });

  test('takeInitial merges the tapped Live Activity and the launch slot (cold start)', () async {
    final s = service();
    liveOpened = {'kind': 'support', 'id': 't1', 'route': '/support/t1'};
    takes = [
      {'to': 'orders', 'source': 'shortcut'},
    ];
    final initial = await s.takeInitial();
    expect(initial, [
      const LaunchRequest.live('/support/t1'),
      const LaunchRequest.open(LaunchKey.orders, source: LaunchSource.shortcut),
    ]);
    expect(await s.takeInitial(), isEmpty);
    s.dispose();
  });

  test('a tapped Live Activity while running becomes a live request', () async {
    final s = service();
    final got = <LaunchRequest>[];
    s.requests.listen(got.add);
    liveOpened = {'kind': 'urgent', 'id': 'u1', 'route': '/c/urgent/requests/u1'};
    await nativeOpened(liveChannel);
    await pumpEventQueue();
    expect(got, [const LaunchRequest.live('/c/urgent/requests/u1')]);
    s.dispose();
  });

  test('quick actions: initialized once; a tapped item becomes a request', () async {
    final quick = _FakeQuick();
    final s = service(quick: quick);
    final got = <LaunchRequest>[];
    s.requests.listen(got.add);
    await pumpEventQueue();
    expect(quick.calls, ['init']);
    quick.handler!('qa_orders');
    quick.handler!('not_ours');
    await pumpEventQueue();
    expect(got, [const LaunchRequest.open(LaunchKey.orders, source: LaunchSource.quickAction)]);
    s.dispose();
  });

  test('requests that come before anyone listens are kept', () async {
    final quick = _FakeQuick();
    final s = service(quick: quick);
    await pumpEventQueue();
    quick.handler!('qa_sos');
    takes = [
      {'to': 'urgent', 'source': 'widget'},
    ];
    await nativeOpened(launchChannel);
    await pumpEventQueue();
    final got = <LaunchRequest>[];
    s.requests.listen(got.add);
    await pumpEventQueue();
    expect(got.map((r) => r.key), [LaunchKey.sos, LaunchKey.urgent]);
    s.dispose();
  });

  test('syncQuickActions: an identical menu is sent once, [] clears, a failure is retried', () async {
    final quick = _FakeQuick();
    final s = service(quick: quick);
    const a = [QuickLaunchItem(key: LaunchKey.ai, title: "AI'ga savol", subtitle: 'Vaziyatingizni yozing')];
    const b = [QuickLaunchItem(key: LaunchKey.sos, title: 'Shoshilinch yordam')];
    await s.syncQuickActions(a);
    await s.syncQuickActions(List.of(a));
    expect(quick.sets, [a]);
    await s.syncQuickActions(b);
    await s.syncQuickActions(const []);
    await s.syncQuickActions(const []);
    expect(quick.calls, ['init', 'set', 'set', 'clear']);

    quick.fail = true;
    await s.syncQuickActions(a);
    quick.fail = false;
    await s.syncQuickActions(a);
    expect(quick.sets.last, a, reason: 'the failed menu is sent again');
    s.dispose();
  });

  test('menu updates are applied in order, the last one wins', () async {
    final quick = _FakeQuick();
    final s = service(quick: quick);
    const a = [QuickLaunchItem(key: LaunchKey.ai, title: 'A')];
    const b = [QuickLaunchItem(key: LaunchKey.sos, title: 'B')];
    final first = s.syncQuickActions(a);
    final second = s.syncQuickActions(b);
    await Future.wait([first, second]);
    expect(quick.sets, [a, b]);
    s.dispose();
  });

  test('disabled (tests, web, desktop): no channel calls, no quick actions', () async {
    final quick = _FakeQuick();
    final s = service(quick: quick, enabled: false);
    takes = [
      {'to': 'sos', 'source': 'widget'},
    ];
    await s.syncQuickActions(const [QuickLaunchItem(key: LaunchKey.sos, title: 'x')]);
    final initial = await s.takeInitial();
    expect(initial, isEmpty);
    expect(launchCalls, isEmpty);
    expect(quick.calls, isEmpty);
    s.dispose();
  });
}
