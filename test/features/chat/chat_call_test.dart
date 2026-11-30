import 'package:flutter_test/flutter_test.dart';

import 'package:tezkor_himoya_app/features/chat/data/models/chat_call.dart';

void main() {
  group('ChatCall.fromJson', () {
    final json = {
      'id': 'c-1',
      'work_id': 'LGT-20261112-0001',
      'room_id': 'r-1',
      'caller_user_id': 'u-adv',
      'call_type': 'video',
      'title': 'Video qo‘ng‘iroq',
      'status': 'ringing',
      'started_at': '2026-11-12T10:00:00Z',
      'ended_at': null,
      'livekit_url': 'wss://lexgo.api.cognilabs.org/livekit',
      'livekit_room': 'room-r-1',
      'livekit_token': 'secret-token',
    };

    test('reads the call row', () {
      final c = ChatCall.fromJson(json);
      expect(c.id, 'c-1');
      expect(c.roomId, 'r-1');
      expect(c.callerUserId, 'u-adv');
      expect(c.isVideo, isTrue);
      expect(c.title, 'Video qo‘ng‘iroq');
      expect(c.status, 'ringing');
      expect(c.isLive, isTrue);
      expect(c.startedAt, DateTime.utc(2026, 11, 12, 10));
      expect(c.endedAt, isNull);
      expect(c.hasToken, isTrue);
      expect(c.raw['livekit_room'], 'room-r-1');
    });

    test('fresh incoming: someone else, live, started within 2 minutes', () {
      final c = ChatCall.fromJson(json);
      final now = DateTime.utc(2026, 11, 12, 10, 1);
      expect(c.isFreshIncomingFor('u-client', now), isTrue);
      expect(c.isFreshIncomingFor('u-adv', now), isFalse);
      expect(c.isFreshIncomingFor('u-client', DateTime.utc(2026, 11, 12, 10, 3)), isFalse);
      final ended = ChatCall.fromJson({...json, 'status': 'ended', 'ended_at': '2026-11-12T10:00:30Z'});
      expect(ended.isLive, isFalse);
      expect(ended.isFreshIncomingFor('u-client', now), isFalse);
    });

    test('missing fields stay empty', () {
      final c = ChatCall.fromJson({'id': 'c-2', 'status': 'ACTIVE'});
      expect(c.isLive, isTrue);
      expect(c.hasToken, isFalse);
      expect(c.isVideo, isFalse);
      expect(c.isFreshIncomingFor('me', DateTime.now().toUtc()), isFalse);
    });
  });
}
