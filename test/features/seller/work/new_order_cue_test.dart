import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:tezkor_himoya_app/core/calls/active_call.dart';
import 'package:tezkor_himoya_app/core/calls/call_session.dart';
import 'package:tezkor_himoya_app/core/platform/call_tones.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/new_order_cue.dart';

/// Yangi buyurtma ovozi va "band" belgisi (2026-11-21, INT-1): ovoz —
/// `call_tones` (yangi buyurtma / ogohlantirish ohangi + qisqa tebranish),
/// band — faol qo'ng'iroq ([activeCallProvider]; ekrani kichraytirilgan bo'lsa ham).

const _session = CallSession(
  sessionId: 'call-1',
  url: 'wss://lk.example/livekit',
  token: 'lk-token',
  room: 'lk-call-1',
  callType: 'audio',
  title: 'Aziz Karimov',
  roomId: 'room-1',
  isCaller: true,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel('tezkor/new_order_cue_test');
  late List<String> sent;
  late Object? reply;

  setUp(() {
    sent = [];
    reply = true;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, (call) async {
      sent.add('${call.method} ${call.arguments}');
      return reply;
    });
  });

  tearDown(
    () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, null),
  );

  test('a new order: the bright two-note tone and a short double buzz; a reminder: the warning tone', () async {
    final cue = ToneNewOrderCue(CallTones(channel: channel, enabled: true));
    await cue.play(NewOrderCueKind.arrived);
    expect(sent, ['tone {kind: newOrder}', 'vibrate {pattern: alert}']);
    sent.clear();
    await cue.play(NewOrderCueKind.reminder);
    expect(sent, ['tone {kind: warning}', 'vibrate {pattern: alert}']);
  });

  test('a light notice (urgent, document request) makes no sound', () async {
    await ToneNewOrderCue(CallTones(channel: channel, enabled: true)).play(NewOrderCueKind.notice);
    expect(sent, isEmpty);
  });

  test('the native part failing does not throw (the sheet shows anyway)', () async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, (call) async {
      sent.add(call.method);
      throw PlatformException(code: 'no_audio');
    });
    await ToneNewOrderCue(CallTones(channel: channel, enabled: true)).play(NewOrderCueKind.arrived);
    expect(sent, ['tone', 'vibrate']);
  });

  test('the app provider plays through call_tones and is silent in widget tests', () async {
    final real = <String>[];
    const tones = MethodChannel(CallTones.channelName);
    final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(tones, (call) async {
      real.add(call.method);
      return true;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(tones, null));
    final c = ProviderContainer();
    addTearDown(c.dispose);
    final cue = c.read(newOrderCueProvider);
    expect(cue, isA<ToneNewOrderCue>());
    await cue.play(NewOrderCueKind.arrived);
    expect(real, isEmpty, reason: 'FLUTTER_TEST: call_tones is off');
  });

  test('busy = an active call (even minimised); free again when it ends', () {
    final c = ProviderContainer();
    addTearDown(c.dispose);
    final seen = <bool>[];
    c.listen(newOrderCallBusyProvider, (_, busy) => seen.add(busy), fireImmediately: true);
    expect(c.read(newOrderCallBusyProvider), isFalse);
    final active = c.read(activeCallProvider.notifier);
    active.open(_session).ignore();
    expect(c.read(newOrderCallBusyProvider), isTrue);
    active.screenShown(c.read(activeCallProvider)!.id, false);
    expect(c.read(newOrderCallBusyProvider), isTrue, reason: 'the call screen is minimised — still a call');
    active.finish(_session);
    expect(c.read(newOrderCallBusyProvider), isFalse);
    expect(seen, [false, true, false]);
  });
}
