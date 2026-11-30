import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tezkor_himoya_app/features/calls/logic/call_controller.dart';
import 'package:tezkor_himoya_app/features/calls/logic/call_view_state.dart';
import 'package:tezkor_himoya_app/features/calls/logic/modules/call_chat.dart';

import 'module_fakes.dart';

// Qo'ng'iroq ichidagi chat (web `CallRoom.tsx`: `{t:'chat', text, at}`):
// LiveKit data kanalida, saqlanmaydi; kontaktlar yuborilmaydi, boshqalarnikida
// yashiriladi; "X qo'shildi / chiqdi"; o'qilmaganlar soni.

const _peer = CallPeer(identity: 'u-client', name: 'Aziz', speaking: false, micMuted: false);
const _third = CallPeer(identity: 'u-3', name: 'Javohir', speaking: false, micMuted: false);

void main() {
  late FakeDataChannel data;
  final session = moduleSession();
  final t0 = DateTime(2026, 11, 23, 14, 5);

  ProviderContainer start({CallViewState call = const CallViewState(phase: CallPhase.live, peers: [_peer])}) {
    data = FakeDataChannel();
    final c = ProviderContainer(
      overrides: moduleOverrides(api: FakeCallApi(), data: data, info: callInfo(), call: call, now: () => t0),
    );
    addTearDown(c.dispose);
    c.listen(callChatProvider(session), (_, _) {});
    return c;
  }

  CallChatController chat(ProviderContainer c) => c.read(callChatProvider(session).notifier);
  CallChatState state(ProviderContainer c) => c.read(callChatProvider(session));

  test('a message from the room: name from the roster, contacts masked, counted as unread while closed', () async {
    final c = start();
    data.receive('u-client', {'t': 'chat', 'text': '  Salom, raqamim +998 90 123 45 67  ', 'at': 1763888700000});
    await pumpEventQueue();
    final m = state(c).messages.single;
    expect(m.name, 'Aziz Karimov');
    expect(m.mine, isFalse);
    expect(m.text, 'Salom, raqamim •••');
    expect(m.at, DateTime.fromMillisecondsSinceEpoch(1763888700000));
    expect(state(c).unread, 1);
    // Takror paket va boshqa turlar e'tiborsiz.
    data.receive('u-client', {'t': 'chat', 'text': 'Salom, raqamim +998 90 123 45 67', 'at': 1763888700000});
    data.receive('u-client', {'t': 'rec', 'on': true});
    data.receive('u-client', {'t': 'chat', 'text': '   '});
    await pumpEventQueue();
    expect(state(c).messages, hasLength(1));
    // Oyna ochildi — o'qildi; ochiq turganda kelgani sanalmaydi.
    chat(c).setOpen(true);
    expect(state(c).unread, 0);
    data.receive('u-client', {'t': 'chat', 'text': 'Yana bir savol', 'at': 1763888760000});
    await pumpEventQueue();
    expect(state(c).unread, 0);
    chat(c).setOpen(false);
    data.receive('u-client', {'t': 'chat', 'text': 'Eshityapsizmi?', 'at': 1763888790000});
    await pumpEventQueue();
    expect(state(c).unread, 1);
  });

  test(
    'send: {t: "chat", text, at} on the data channel, shown as mine; contacts and empty text are not sent',
    () async {
      final c = start();
      expect(await chat(c).send('   '), CallChatSend.empty);
      expect(await chat(c).send('Telegram: @aziz_karimov'), CallChatSend.contacts);
      expect(await chat(c).send('Yozing: aziz@example.com'), CallChatSend.contacts);
      expect(await chat(c).send('https://example.com/x'), CallChatSend.contacts);
      expect(data.sentMessages, isEmpty);
      expect(await chat(c).send('  Hujjatni ko\'rdim  '), CallChatSend.sent);
      expect(data.sentMessages.single, {'t': 'chat', 'text': "Hujjatni ko'rdim", 'at': t0.millisecondsSinceEpoch});
      expect(state(c).messages.single.mine, isTrue);
      expect(state(c).messages.single.text, "Hujjatni ko'rdim");
      expect(state(c).unread, 0);
      // Kanal yopiq — yuborilmadi (xabar ro'yxatga qo'shilmaydi).
      data.open = false;
      expect(await chat(c).send('Ikkinchi xabar'), CallChatSend.failed);
      expect(state(c).messages, hasLength(1));
    },
  );

  test('"joined" / "left" lines from the call; quiet while reconnecting and just after it', () async {
    final c = start();
    final ctrl = c.read(callControllerProvider(session).notifier) as ScriptedCall;
    ctrl.emit(const CallViewState(phase: CallPhase.live, peers: [_peer, _third]));
    ctrl.emit(const CallViewState(phase: CallPhase.live, peers: [_peer]));
    final lines = state(c).messages;
    expect(
      [for (final m in lines) (m.kind, m.from, m.name)],
      [(CallChatKind.joined, 'u-3', 'Javohir Tursunov'), (CallChatKind.left, 'u-3', 'Javohir Tursunov')],
    );
    expect(state(c).unread, 0, reason: 'system lines are not unread messages');
    // Qayta ulanish: LiveKit hammani qayta "kiritadi" — jim.
    ctrl.emit(const CallViewState(phase: CallPhase.reconnecting, peers: []));
    ctrl.emit(const CallViewState(phase: CallPhase.live, peers: [_peer]));
    expect(state(c).messages, hasLength(2));
  });

  test('check: what the composer allows', () {
    expect(CallChatController.check(''), CallChatSend.empty);
    expect(CallChatController.check('Assalomu alaykum'), CallChatSend.sent);
    expect(CallChatController.check('90 123 45 67 ga qo\'ng\'iroq qiling'), CallChatSend.contacts);
    expect(
      CallChatController.check('Zoom: https://zoom.us/j/123'),
      CallChatSend.sent,
      reason: 'call links are allowed',
    );
  });
}
