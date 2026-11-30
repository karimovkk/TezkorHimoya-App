import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tezkor_himoya_app/core/calls/call_session.dart';
import 'package:tezkor_himoya_app/core/platform/call_device.dart';
import 'package:tezkor_himoya_app/core/providers.dart';
import 'package:tezkor_himoya_app/core/realtime/user_socket.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/storage/prefs.dart';
import 'package:tezkor_himoya_app/features/calls/data/calls_repository.dart';
import 'package:tezkor_himoya_app/features/calls/logic/call_controller.dart';
import 'package:tezkor_himoya_app/features/calls/logic/call_view_state.dart';

import '../features/calls/call_fakes.dart';

/// `tezkor/call_device` kanali: Dart o'rami (shartnoma) va qo'ng'iroq
/// boshqaruvi bilan bog'lanishi — start/update/stop tartibi, ekran, yaqinlik
/// sensori, bildirishnoma tugmalari.

const _info = CallDeviceInfo(title: 'Dilnoza', video: false, muted: false);

/// Provider oilasi kaliti — sessiya nusxasi: testda doim o'sha `const`.
const _audio = CallSession(
  sessionId: 'call-1',
  url: 'wss://lk.example/livekit',
  token: 'lk-token',
  room: 'lk-room',
  callType: 'audio',
  title: 'Tezkor advokat',
  roomId: 'room-1',
  isCaller: true,
);
const _video = CallSession(
  sessionId: 'call-1',
  url: 'wss://lk.example/livekit',
  token: 'lk-token',
  room: 'lk-room',
  callType: 'video',
  title: 'Tezkor advokat',
  roomId: 'room-1',
  isCaller: true,
);
const _callee = CallSession(
  sessionId: 'call-1',
  url: 'wss://lk.example/livekit',
  token: 'lk-token',
  room: 'lk-room',
  callType: 'audio',
  title: 'Tezkor advokat',
  roomId: 'room-1',
);

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 3; i++) {
    await tester.pump(Duration.zero);
  }
}

/// Ulangan qo'ng'iroq: haqiqiy [CallDevice] soxta kanal ustida.
Future<({ProviderContainer container, FakeDeviceChannel channel, FakeCallMedia media, FakeCallsRepository repo})> _call(
  WidgetTester tester,
  CallSession session, {
  bool headset = false,
}) async {
  SharedPreferences.setMockInitialValues({});
  final prefs = Prefs(await SharedPreferences.getInstance());
  final channel = FakeDeviceChannel();
  final media = FakeCallMedia()..headset = headset;
  final repo = FakeCallsRepository(
    onCall: (_, _) async => fakeCallInfo(people: const {'u-client': 'joined', 'u-adv': 'joined'}),
  );
  final container = ProviderContainer(
    retry: (_, _) => null,
    overrides: [
      sessionProvider.overrideWith(SignedInClient.new),
      userSocketProvider.overrideWithValue(FakeUserSocket()),
      callsRepositoryProvider.overrideWithValue(repo),
      callMediaProvider.overrideWithValue(media),
      callDeviceProvider.overrideWithValue(channel.device),
      prefsProvider.overrideWithValue(prefs),
    ],
  );
  container.listen(callControllerProvider(session), (_, _) {});
  await _settle(tester);
  return (container: container, channel: channel, media: media, repo: repo);
}

Future<void> _close(WidgetTester tester, ProviderContainer container, FakeDeviceChannel channel) async {
  container.dispose();
  await _settle(tester);
  channel.dispose();
}

void main() {
  group('CallDevice — the channel contract', () {
    testWidgets('start, update and stop carry {title, video, startedAtMs, muted}', (tester) async {
      final ch = FakeDeviceChannel();
      final at = DateTime.fromMillisecondsSinceEpoch(1763700000000);
      expect(await ch.device.start('call-1', _info), isTrue);
      expect(
        await ch.device.update('call-1', CallDeviceInfo(title: 'Dilnoza', video: true, muted: true, startedAt: at)),
        isTrue,
      );
      await ch.device.keepScreenOn('call-1', true);
      await ch.device.proximity('call-1', false);
      await ch.device.stop('call-1');
      expect(ch.methods, ['start', 'update', 'keepScreenOn', 'proximity', 'stop']);
      expect(ch.argsOf('start').single, {'title': 'Dilnoza', 'video': false, 'startedAtMs': null, 'muted': false});
      expect(ch.argsOf('update').single, {
        'title': 'Dilnoza',
        'video': true,
        'startedAtMs': 1763700000000,
        'muted': true,
      });
      expect(ch.argsOf('keepScreenOn').single, {'on': true});
      expect(ch.argsOf('proximity').single, {'on': false});
      ch.dispose();
    });

    testWidgets("a newer call owns the service — the old one's late update and stop are dropped", (tester) async {
      final ch = FakeDeviceChannel();
      await ch.device.start('old', _info);
      await ch.device.start('new', _info);
      expect(await ch.device.update('old', _info), isFalse);
      await ch.device.stop('old');
      await ch.device.keepScreenOn('old', false);
      expect(ch.methods, ['start', 'start']);
      expect(ch.device.owns('new'), isTrue);
      await ch.device.stop('new');
      expect(ch.device.owns('new'), isFalse);
      expect(ch.methods.last, 'stop');
      ch.dispose();
    });

    testWidgets('permissions answer with a bool; a native error is swallowed', (tester) async {
      final ch = FakeDeviceChannel();
      ch.answers['ensureBluetoothPermission'] = false;
      expect(await ch.device.ensureBluetoothPermission(), isFalse);
      expect(await ch.device.requestNotificationPermission(), isTrue);
      ch.failing.add('start');
      expect(await ch.device.start('call-1', _info), isFalse);
      ch.dispose();

      // Native qismi yo'q (eski build): xato emas, shunchaki false.
      const missing = 'tezkor/call_device_missing';
      final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMessageHandler(missing, (_) async => null);
      final none = CallDevice(channel: const MethodChannel(missing), enabled: true);
      expect(await none.start('call-1', _info), isFalse);
      await none.stop('call-1');
      messenger.setMockMessageHandler(missing, null);
      const MethodChannel(missing).setMethodCallHandler(null);
    });

    testWidgets('a disabled device (tests, other platforms) sends nothing', (tester) async {
      final ch = FakeDeviceChannel();
      final off = CallDevice(channel: FakeDeviceChannel.channel, enabled: false);
      expect(await off.start('call-1', _info), isFalse);
      await off.keepScreenOn('call-1', true);
      expect(await off.ensureBluetoothPermission(), isFalse);
      expect(ch.calls, isEmpty);
      ch.dispose();
    });

    testWidgets('notification buttons arrive as actions; unknown names are ignored', (tester) async {
      final ch = FakeDeviceChannel();
      final got = <CallDeviceAction>[];
      final sub = ch.device.actions.listen(got.add);
      await ch.press('mute');
      await ch.press('end');
      await ch.press('reboot');
      await tester.pump();
      expect(got, [CallDeviceAction.mute, CallDeviceAction.end]);
      unawaited(sub.cancel());
      ch.dispose();
    });
  });

  group('CallController ↔ device', () {
    testWidgets('an audio call: start on join, update on change, stop at the end — in that order', (tester) async {
      final r = await _call(tester, _audio);
      final ch = r.channel;
      expect(ch.methods.first, 'start');
      expect(ch.argsOf('start').single, {
        'title': 'Tezkor advokat',
        'video': false,
        'startedAtMs': null,
        'muted': false,
      }, reason: 'a caller still ringing has no timer yet');
      expect(ch.argsOf('proximity').single, {'on': true}, reason: 'audio, earpiece, no headset');
      expect(ch.methods, isNot(contains('keepScreenOn')));

      r.media.room.join('u-adv', name: 'Dilnoza Rahimova');
      await _settle(tester);
      final update = ch.argsOf('update').last;
      expect(update['title'], 'Ism u-adv', reason: 'the name from the call roster');
      expect(update['startedAtMs'], isA<int>());

      final ctrl = r.container.read(callControllerProvider(_audio).notifier);
      await ctrl.toggleMic();
      await _settle(tester);
      expect(ch.argsOf('update').last['muted'], isTrue);

      await ctrl.toggleSpeaker();
      await _settle(tester);
      expect(ch.argsOf('proximity').last, {'on': false}, reason: 'the speaker is on');

      await ctrl.hangUp();
      await _settle(tester);
      expect(ch.methods.last, 'stop');
      final stops = ch.methods.where((m) => m == 'stop').length;
      expect(stops, 1);
      final after = ch.calls.length;
      await _close(tester, r.container, ch);
      expect(ch.calls, hasLength(after), reason: 'nothing after stop');
    });

    testWidgets('a video call keeps the screen on and never uses the proximity sensor', (tester) async {
      final r = await _call(tester, _video);
      final ch = r.channel;
      expect(ch.argsOf('start').single['video'], isTrue);
      expect(ch.argsOf('keepScreenOn').single, {'on': true});
      expect(ch.methods, isNot(contains('proximity')));

      final ctrl = r.container.read(callControllerProvider(_video).notifier);
      await ctrl.hangUp();
      await _settle(tester);
      expect(ch.argsOf('keepScreenOn').last, {'on': false});
      expect(ch.methods.last, 'stop');
      await _close(tester, r.container, ch);
    });

    testWidgets('a headset turns the proximity sensor off', (tester) async {
      final r = await _call(tester, _callee);
      final ch = r.channel;
      expect(ch.argsOf('proximity').last, {'on': true});
      r.media.headset = true;
      r.media.routeChanged();
      await _settle(tester);
      expect(ch.argsOf('proximity').last, {'on': false});
      await _close(tester, r.container, ch);
    });

    testWidgets('the notification "mute" toggles the mic, "end" hangs up', (tester) async {
      final r = await _call(tester, _callee);
      final ch = r.channel;
      const s = _callee;
      expect(r.container.read(callControllerProvider(s)).micOn, isTrue);

      await ch.press('mute');
      await _settle(tester);
      expect(r.container.read(callControllerProvider(s)).micOn, isFalse);
      expect(ch.argsOf('update').last['muted'], isTrue);

      await ch.press('end');
      await _settle(tester);
      expect(r.container.read(callControllerProvider(s)).phase, CallPhase.ended);
      expect(r.repo.hungUp, [(callId: 'call-1', isCaller: false)]);
      expect(ch.methods.last, 'stop');
      await _close(tester, r.container, ch);
    });

    testWidgets('a dropped call stops the service; "try again" starts it again', (tester) async {
      final r = await _call(tester, _callee);
      final ch = r.channel;
      r.media.room.join('u-adv');
      await _settle(tester);
      r.media.room.drop();
      await _settle(tester);
      const s = _callee;
      expect(r.container.read(callControllerProvider(s)).dropped, isTrue);
      expect(ch.methods.last, 'stop');

      unawaited(r.container.read(callControllerProvider(s).notifier).retry());
      await settleCall(tester);
      expect(ch.methods.where((m) => m == 'start'), hasLength(2));
      await _close(tester, r.container, ch);
    });

    testWidgets('closing the screen without hanging up stops the service too', (tester) async {
      final r = await _call(tester, _audio);
      final ch = r.channel;
      expect(ch.methods.first, 'start');
      await _close(tester, r.container, ch);
      expect(ch.methods.where((m) => m == 'stop'), hasLength(1));
      expect(ch.argsOf('proximity').last, {'on': false});
      expect(r.repo.hungUp, [(callId: 'call-1', isCaller: true)]);
    });
  });
}
