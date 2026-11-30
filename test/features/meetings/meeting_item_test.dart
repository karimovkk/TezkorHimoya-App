import 'package:flutter_test/flutter_test.dart';
import 'package:tezkor_himoya_app/features/meetings/data/models/meeting_item.dart';

/// `GET /calls/invited` qatori (web `MeetingLauncher.loadHistory`).
void main() {
  group('MeetingItem.fromJson', () {
    test('reads every documented key', () {
      final m = MeetingItem.fromJson({
        'room_id': ' room-1 ',
        'call_id': 'call-1',
        'call_type': 'video',
        'title': ' Ish bo\'yicha maslahat ',
        'caller_name': 'Dilshod Rahimov',
        'caller_user_id': 'u-adv',
        'status': 'JOINED',
        'call_status': 'Active',
        'started_at': '2026-11-23T09:48:00Z',
        'auto_end_at': '2026-11-23 10:48:00',
        'ended_at': null,
        'duration_seconds': 312.4,
        'participant_count': 4,
        'can_start_now': true,
      });
      expect(m.roomId, 'room-1');
      expect(m.callId, 'call-1');
      expect(m.callType, 'video');
      expect(m.isAudio, isFalse);
      expect(m.title, "Ish bo'yicha maslahat");
      expect(m.callerName, 'Dilshod Rahimov');
      expect(m.callerUserId, 'u-adv');
      expect(m.status, 'joined');
      expect(m.callStatus, 'active');
      expect(m.startedAt, DateTime.utc(2026, 11, 23, 9, 48));
      expect(m.autoEndAt, DateTime.utc(2026, 11, 23, 10, 48), reason: 'zoneless server time is UTC');
      expect(m.endedAt, isNull);
      expect(m.durationSeconds, 312);
      expect(m.seconds, 312);
      expect(m.participantCount, 4);
      expect(m.canStartNow, isTrue);
    });

    test('fallback keys: id, room aliases, host aliases, scheduled_at, participants[], status', () {
      final m = MeetingItem.fromJson({
        'id': 'call-2',
        'secure_chat_room_id': 'room-2',
        'call_type': 'AUDIO',
        'host_name': 'Operator',
        'host_user_id': 'u-op',
        'status': 'invited',
        'scheduled_at': '2026-11-24T08:00:00Z',
        'participants': [
          {'user_id': 'a'},
          {'user_id': 'b'},
        ],
        'can_start_now': 'yes',
      });
      expect(m.callId, 'call-2');
      expect(m.roomId, 'room-2');
      expect(m.isAudio, isTrue);
      expect(m.callerName, 'Operator');
      expect(m.callerUserId, 'u-op');
      expect(m.callStatus, 'invited', reason: 'web: call_status ?? status');
      expect(m.startedAt, DateTime.utc(2026, 11, 24, 8));
      expect(m.participantCount, 2);
      expect(m.canStartNow, isNull, reason: 'only a real boolean counts');
      expect(m.title, '');
      expect(MeetingItem.fromJson({'call_type': 'screen'}).callType, 'video');
      expect(MeetingItem.fromJson({'chat_room_id': 'r', 'call_session_id': 'c'}).roomId, 'r');
    });

    test('duration falls back to ended − started', () {
      final m = MeetingItem.fromJson({
        'room_id': 'r',
        'call_id': 'c',
        'started_at': '2026-11-23T09:00:00Z',
        'ended_at': '2026-11-23T09:12:34Z',
      });
      expect(m.seconds, 754);
      final odd = MeetingItem.fromJson({
        'room_id': 'r',
        'call_id': 'c',
        'started_at': '2026-11-23T09:00:00Z',
        'ended_at': '2026-11-23T08:00:00Z',
      });
      expect(odd.seconds, 0);
    });
  });

  test('parseList: bare list or items/data/calls; rows without ids are dropped', () {
    final row = {'room_id': 'r1', 'call_id': 'c1'};
    expect(MeetingItem.parseList([row]).single.callId, 'c1');
    expect(
      MeetingItem.parseList({
        'items': [row],
      }),
      hasLength(1),
    );
    expect(
      MeetingItem.parseList({
        'data': [row],
      }),
      hasLength(1),
    );
    expect(
      MeetingItem.parseList({
        'calls': [row],
      }),
      hasLength(1),
    );
    expect(
      MeetingItem.parseList([
        row,
        {'room_id': 'r2'},
        {'call_id': 'c3'},
        'junk',
      ]),
      hasLength(1),
    );
    expect(MeetingItem.parseList(null), isEmpty);
  });
}
