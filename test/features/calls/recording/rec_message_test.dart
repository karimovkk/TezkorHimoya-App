import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:tezkor_himoya_app/features/calls/logic/recording/rec_message.dart';

List<int> _json(String s) => utf8.encode(s);

void main() {
  group('encode — byte-exact web JSON (CallRoom.tsx JSON.stringify key order)', () {
    const at = 1763702100123;
    final cases = <RecMessage, String>{
      const RecOn(on: true, at: at): '{"t":"rec","on":true,"at":1763702100123}',
      const RecOn(on: false, at: at): '{"t":"rec","on":false,"at":1763702100123}',
      const RoleAnnounce(at: at): '{"t":"role","approver":true,"at":1763702100123}',
      const RecAsk(at: at): '{"t":"recask","mode":"audio","at":1763702100123}',
      const RecAnswer(to: 'u7', allowed: true, at: at): '{"t":"recans","to":"u7","allowed":true,"at":1763702100123}',
      const ConsentAsk(id: 'a1b2c3d4', at: at):
          '{"t":"th.recconsent","id":"a1b2c3d4","mode":"audio","at":1763702100123}',
      const ConsentSeen(id: 'a1b2c3d4', to: 's1', at: at):
          '{"t":"th.recconsent.seen","id":"a1b2c3d4","to":"s1","at":1763702100123}',
      const ConsentAnswer(id: 'a1b2c3d4', to: 's1', allowed: false, at: at):
          '{"t":"th.recconsent.answer","id":"a1b2c3d4","to":"s1","allowed":false,"at":1763702100123}',
      const ConsentCancel(id: 'a1b2c3d4', at: at): '{"t":"th.recconsent.cancel","id":"a1b2c3d4","at":1763702100123}',
    };
    for (final e in cases.entries) {
      test(e.value, () {
        expect(utf8.decode(e.key.encode()), e.value);
        // Round trip.
        final back = RecMessage.decode(e.key.encode());
        expect(back, isNotNull);
        expect(jsonEncode(back!.toJson()), e.value);
      });
    }
  });

  group('decode — web shapes', () {
    test('rec: on only when exactly true (web `msg.on === true`)', () {
      expect((RecMessage.decode(_json('{"t":"rec","on":true,"at":5}'))! as RecOn).on, isTrue);
      expect((RecMessage.decode(_json('{"t":"rec","on":"true"}'))! as RecOn).on, isFalse);
      expect((RecMessage.decode(_json('{"t":"rec"}'))! as RecOn).at, 0);
    });

    test('role: only an approver announcement counts', () {
      expect(RecMessage.decode(_json('{"t":"role","approver":true,"at":1}')), isA<RoleAnnounce>());
      expect(RecMessage.decode(_json('{"t":"role","approver":false}')), isNull);
    });

    test('recask: screen or audio; recans: to and allowed', () {
      expect((RecMessage.decode(_json('{"t":"recask","mode":"screen"}'))! as RecAsk).mode, 'screen');
      expect((RecMessage.decode(_json('{"t":"recask","mode":"x"}'))! as RecAsk).mode, 'audio');
      final a = RecMessage.decode(_json('{"t":"recans","to":" u1 ","allowed":true}'))! as RecAnswer;
      expect(a.to, 'u1');
      expect(a.allowed, isTrue);
      final b = RecMessage.decode(_json('{"t":"recans","allowed":1}'))! as RecAnswer;
      expect(b.to, '');
      expect(b.allowed, isFalse);
    });

    test('th.* messages need an id', () {
      expect(RecMessage.decode(_json('{"t":"th.recconsent","mode":"audio"}')), isNull);
      expect(RecMessage.decode(_json('{"t":"th.recconsent.cancel","id":""}')), isNull);
      final long = 'x' * 200;
      expect(RecMessage.decode(_json('{"t":"th.recconsent","id":"$long"}')), isNull);
    });
  });

  test('other data-channel traffic and garbage are ignored, never thrown', () {
    for (final raw in [
      '{"t":"chat","text":"salom","at":1}',
      '{"t":"guard","why":"capture","at":1}',
      '{"t":"extans","allowed":true,"at":1}',
      '{"t":5}',
      '{"text":"no type"}',
      '[1,2,3]',
      '"rec"',
      'not json',
      '',
    ]) {
      expect(RecMessage.decode(_json(raw)), isNull, reason: raw);
    }
    expect(RecMessage.decode([0xff, 0xfe, 0x00]), isNull);
    expect(RecMessage.decode(List.filled(70000, 32)), isNull);
  });
}
