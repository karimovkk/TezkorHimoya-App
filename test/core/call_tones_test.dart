import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tezkor_himoya_app/core/calls/call_system.dart';
import 'package:tezkor_himoya_app/core/platform/call_notify.dart';
import 'package:tezkor_himoya_app/core/platform/call_tones.dart';

import '../features/calls/call_fakes.dart';

/// `tezkor/call_tones` va `tezkor/call_notify` kanallari shartnomasi (native
/// qismi — Android `calls/CallTonesPlugin.kt`, `CallNotifyPlugin.kt`, iOS
/// `CallTonesBridge.swift`): nomlar va argumentlar o'zgarmasin.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('CallTones', () {
    late FakeTonesChannel ch;
    setUp(() => ch = FakeTonesChannel());
    tearDown(() => ch.dispose());

    test('every method and its arguments', () async {
      final t = ch.tones;
      expect(await t.ringtone(true), isTrue);
      await t.ringtone(false);
      await t.ringback(true);
      await t.ringback(false);
      for (final kind in CallTone.values) {
        await t.tone(kind);
      }
      for (final p in CallVibration.values) {
        await t.vibrate(p);
      }
      await t.stopAll();
      expect(ch.log, [
        'ringtone:on',
        'ringtone:off',
        'ringback:on',
        'ringback:off',
        'tone:join',
        'tone:leave',
        'tone:end',
        'tone:newOrder',
        'tone:warning',
        'vibrate:ring',
        'vibrate:alert',
        'vibrate:stop',
        'stopAll',
      ]);
      expect(ch.calls.first.arguments, {'on': true});
      expect(ch.calls.last.arguments, isNull);
    });

    test('a native error or a missing plugin is swallowed (false)', () async {
      final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(FakeTonesChannel.channel, (c) async {
        if (c.method == 'stopAll') throw PlatformException(code: 'tones_error');
        if (c.method == 'tone') throw MissingPluginException();
        return false;
      });
      final t = ch.tones;
      expect(await t.stopAll(), isFalse);
      expect(await t.tone(CallTone.end), isFalse);
      expect(await t.ringtone(true), isFalse, reason: 'native said no');
    });

    test('disabled (tests, other platforms): nothing reaches the channel', () async {
      final off = CallTones(channel: FakeTonesChannel.channel, enabled: false);
      expect(await off.ringtone(true), isFalse);
      expect(await off.stopAll(), isFalse);
      expect(ch.calls, isEmpty);
      expect(CallTones().enabled, isFalse, reason: 'FLUTTER_TEST');
    });
  });

  group('CallNotify', () {
    late FakeNotifyChannel ch;
    setUp(() => ch = FakeNotifyChannel());
    tearDown(() => ch.dispose());

    test('showIncoming carries {callId, roomId, callType, title, caller, kind, timeoutSec}', () async {
      final n = ch.notify;
      expect(
        await n.showIncoming(
          callId: ' call-1 ',
          roomId: 'room-1',
          video: true,
          title: 'Tezkor advokat',
          caller: 'Dilshod',
          kind: 'meet',
          timeoutSec: 60,
        ),
        isTrue,
      );
      expect(ch.argsOf('showIncoming').single, {
        'callId': 'call-1',
        'roomId': 'room-1',
        'callType': 'video',
        'title': 'Tezkor advokat',
        'caller': 'Dilshod',
        'kind': 'meet',
        'timeoutSec': 60,
      });

      // Muddat native chegarasida (5…120); audio standart.
      await n.showIncoming(callId: 'c2', timeoutSec: 1);
      await n.showIncoming(callId: 'c3', timeoutSec: 999);
      expect(ch.argsOf('showIncoming')[1]['timeoutSec'], 5);
      expect(ch.argsOf('showIncoming')[1]['callType'], 'audio');
      expect(ch.argsOf('showIncoming')[2]['timeoutSec'], 120);

      // `callId` siz — kanalga yetmaydi.
      expect(await n.showIncoming(callId: '  '), isFalse);
      expect(await n.cancel(''), isFalse);
      expect(ch.argsOf('showIncoming'), hasLength(3));
    });

    test('cancel, canFullScreen, openFullScreenSettings; only a true answer is true', () async {
      final n = ch.notify;
      expect(await n.cancel('call-1'), isTrue);
      expect(ch.argsOf('cancel').single, {'callId': 'call-1'});
      ch.answers['canFullScreen'] = false;
      expect(await n.canFullScreen(), isFalse);
      expect(await n.openFullScreenSettings(), isTrue);
      ch.answers['showIncoming'] = null;
      expect(await n.showIncoming(callId: 'x'), isFalse, reason: 'notifications off');
    });

    test('native → Dart: answer, decline, opened (callId as text or number); unknown — notImplemented', () async {
      final got = <CallNotifyEvent>[];
      final sub = ch.notify.events.listen(got.add);
      expect(
        await ch.send('answer', {'callId': 'call-1', 'roomId': 'room-1', 'callType': 'video', 'kind': 'chat'}),
        'ok',
      );
      expect(await ch.send('decline', {'callId': 42, 'roomId': 'r', 'callType': 'audio', 'kind': 'support'}), 'ok');
      expect(await ch.send('opened', {'callId': ' c-3 '}), 'ok');
      expect(await ch.send('bogus', {'callId': 'x'}), 'missing');
      // `callId` siz — hodisa yo'q, lekin javob beriladi (native qayta yubormaydi).
      expect(await ch.send('answer', const {}), 'ok');
      await pumpEventQueue();
      expect(
        [for (final e in got) e.action],
        [CallNotifyAction.answer, CallNotifyAction.decline, CallNotifyAction.opened],
      );
      expect(got[0].callId, 'call-1');
      expect(got[0].roomId, 'room-1');
      expect(got[0].video, isTrue);
      expect(got[1].callId, '42');
      expect(got[1].kind, 'support');
      expect(got[1].video, isFalse);
      expect(got[2].callId, 'c-3');
      await sub.cancel();
    });

    test('disabled (tests, iOS): nothing is sent, no handler', () async {
      final off = CallNotify(channel: const MethodChannel('tezkor/call_notify_off'), enabled: false);
      expect(await off.showIncoming(callId: 'call-1'), isFalse);
      expect(await off.cancel('call-1'), isFalse);
      expect(ch.calls, isEmpty);
      expect(CallNotify().enabled, isFalse, reason: 'FLUTTER_TEST');
    });
  });

  test('no system call UI yet: the app rings itself; every report is a no-op', () async {
    const s = NoCallSystem();
    expect(s.systemUiActive, isFalse);
    expect(await s.actions.isEmpty, isTrue);
    await s.reportIncoming(const CallSystemCall(callId: 'c', title: 'Dilshod'));
    await s.startOutgoing(const CallSystemCall(callId: 'c'));
    await s.reportConnecting('c');
    await s.reportConnected('c');
    await s.setMuted('c', true);
    await s.reportEnded('c', reason: CallSystemEnd.unanswered);
  });
}
