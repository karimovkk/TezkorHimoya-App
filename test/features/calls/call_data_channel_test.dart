import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:livekit_client/livekit_client.dart' as lk;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tezkor_himoya_app/core/calls/call_session.dart';
import 'package:tezkor_himoya_app/core/platform/call_device.dart';
import 'package:tezkor_himoya_app/core/providers.dart';
import 'package:tezkor_himoya_app/core/realtime/user_socket.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/storage/prefs.dart';
import 'package:tezkor_himoya_app/features/calls/data/calls_repository.dart';
import 'package:tezkor_himoya_app/features/calls/logic/call_controller.dart';
import 'package:tezkor_himoya_app/features/calls/logic/call_data_channel.dart';

import 'call_fakes.dart';

/// LiveKit data kanali: `{t: ...}` JSON o'qish (buzilgani — jim), ishonchli
/// yuborish (adresat bilan), qo'ng'iroq boshqaruvchisi xonasiga ulanishi.

List<int> _bytes(Object v) => utf8.encode(jsonEncode(v));

lk.DataReceivedEvent _data(Object v, {String from = 'u-adv'}) =>
    lk.DataReceivedEvent(participant: FakeRemoteParticipant(from, ''), data: _bytes(v), topic: null);

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 3; i++) {
    await tester.pump(Duration.zero);
  }
}

void main() {
  group('CallDataMessage', () {
    test('decodes a JSON object with t; anything else is null, never an error', () {
      final m = CallDataMessage.decode(_bytes({'t': 'chat', 'text': 'Salom', 'at': 1}), from: 'u-adv')!;
      expect(m.type, 'chat');
      expect(m.data['text'], 'Salom');
      expect(m.from, 'u-adv');

      expect(CallDataMessage.decode(_bytes({'text': 'no type'})), isNull);
      expect(CallDataMessage.decode(_bytes({'t': ''})), isNull);
      expect(CallDataMessage.decode(_bytes({'t': 5})), isNull);
      expect(CallDataMessage.decode(_bytes(['t', 'chat'])), isNull);
      expect(CallDataMessage.decode(utf8.encode('{not json')), isNull);
      expect(CallDataMessage.decode(const []), isNull);
      final huge = _bytes({'t': 'chat', 'text': 'x' * (CallDataMessage.maxBytes + 1)});
      expect(CallDataMessage.decode(huge), isNull);
    });

    test('encodes like JSON.stringify (key order kept); needs t; size-limited', () {
      final bytes = CallDataMessage.encode({'t': 'extans', 'allowed': true, 'at': 7})!;
      expect(utf8.decode(bytes), '{"t":"extans","allowed":true,"at":7}');
      expect(CallDataMessage.encode({'allowed': true}), isNull);
      expect(CallDataMessage.encode({'t': 'chat', 'text': 'x' * CallDataMessage.maxBytes}), isNull);
    });
  });

  group('CallDataChannel', () {
    test('a room attached: messages arrive with the sender; reliable send with recipients', () async {
      final room = FakeLkRoom([])..connected = true;
      final channel = CallDataChannel();
      final got = <CallDataMessage>[];
      channel.messages.listen(got.add);
      expect(channel.ready, isFalse);
      expect(await channel.send({'t': 'chat', 'text': 'hi'}), isFalse, reason: 'no room yet');

      channel.attach(room);
      expect(channel.ready, isTrue);
      expect(channel.myIdentity, 'u-client');
      room
        ..emit(_data({'t': 'rec', 'on': true, 'at': 1}))
        ..emit(_data({'nope': 1}));
      await pumpEventQueue();
      expect(got.single.type, 'rec');
      expect(got.single.from, 'u-adv');

      expect(await channel.send({'t': 'recans', 'to': 'u-adv', 'allowed': true}, to: ['u-adv', ' ']), isTrue);
      expect(await channel.send({'t': 'chat', 'text': 'Hammaga'}), isTrue);
      final sent = room.local.published;
      expect(sent, hasLength(2));
      expect(sent.first.reliable, isTrue);
      expect(sent.first.to, ['u-adv']);
      expect(sent.last.to, isNull, reason: 'everyone');
      expect(jsonDecode(utf8.decode(sent.last.data)), {'t': 'chat', 'text': 'Hammaga'});

      expect(await channel.send({'text': 'no type'}), isFalse);
      room.local.publishFails = true;
      expect(await channel.send({'t': 'chat', 'text': 'x'}), isFalse);

      channel.detach();
      room.emit(_data({'t': 'chat', 'text': 'late'}));
      await pumpEventQueue();
      expect(got, hasLength(1), reason: 'detached');
      await channel.dispose();
    });

    test('a new room (try again) replaces the old one', () async {
      final a = FakeLkRoom([])..connected = true;
      final b = FakeLkRoom([])..connected = true;
      final channel = CallDataChannel();
      final got = <String>[];
      channel.messages.listen((m) => got.add(m.data['text'] as String));
      channel.attach(a);
      channel.attach(b);
      a.emit(_data({'t': 'chat', 'text': 'old'}));
      b.emit(_data({'t': 'chat', 'text': 'new'}));
      await pumpEventQueue();
      expect(got, ['new']);
      await channel.dispose();
    });
  });

  testWidgets('the call controller attaches its LiveKit room: modules read and write through callDataProvider', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = Prefs(await SharedPreferences.getInstance());
    final media = FakeCallMedia();
    final device = FakeDeviceChannel();
    final container = ProviderContainer(
      retry: (_, _) => null,
      overrides: [
        sessionProvider.overrideWith(SignedInClient.new),
        userSocketProvider.overrideWithValue(FakeUserSocket()),
        callsRepositoryProvider.overrideWithValue(FakeCallsRepository()),
        callMediaProvider.overrideWithValue(media),
        callDeviceProvider.overrideWithValue(device.device),
        prefsProvider.overrideWithValue(prefs),
      ],
    );
    const session = CallSession(
      sessionId: 'call-1',
      url: 'wss://lk.example/livekit',
      token: 'lk-token',
      room: 'lk-room',
      callType: 'audio',
      roomId: 'room-1',
    );
    container.listen(callControllerProvider(session), (_, _) {});
    await _settle(tester);

    final channel = container.read(callDataProvider(session));
    final got = <CallDataMessage>[];
    channel.messages.listen(got.add);
    media.room.emit(_data({'t': 'chat', 'text': 'Assalomu alaykum', 'at': 3}));
    await _settle(tester);
    expect(got.single.data['text'], 'Assalomu alaykum');
    expect(await channel.send({'t': 'chat', 'text': 'Va alaykum', 'at': 4}), isTrue);
    expect(media.room.local.published, hasLength(1));

    container.dispose();
    await _settle(tester);
    expect(channel.ready, isFalse, reason: 'the call is over');
    device.dispose();
  });
}
