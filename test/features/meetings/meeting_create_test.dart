import 'package:flutter_test/flutter_test.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/features/meetings/logic/meeting_actions.dart';

import 'meetings_fakes.dart';

/// Yangi uchrashuv va qo'shilish so'rovlari (web `MeetingLauncher.start`,
/// `getCallJoinToken`) — soxta [ApiClient] bilan, tarmoqsiz.
void main() {
  group('create', () {
    test('room (me — seller side, first pick — client side), then a 60-min video call inviting everyone', () async {
      final api = MeetingsFakeApi({
        'POST /secure-chats': (_) => {'id': 'room-9', 'kind': 'meeting'},
        'POST /secure-chats/room-9/calls': (_) => {
          'id': 'call-9',
          'room_id': 'room-9',
          'call_type': 'video',
          'livekit_url': 'https://lk.example/livekit',
          'livekit_token': 'tok-9',
          'livekit_room': 'lk-9',
          'quality_policy': {'video_enabled': true},
        },
      });
      final s = await meetingsRepoWith(api)
          .create(me: 'u-adv', participantIds: ['u-client', 'u-yur'], title: 'Aziz Karimov va yana 1 kishi');
      expect(api.sent.map((r) => '${r.method} ${r.path}'), ['POST /secure-chats', 'POST /secure-chats/room-9/calls']);
      expect(api.sent[0].body, {'client_user_id': 'u-client', 'seller_user_id': 'u-adv'});
      expect(api.sent[1].body, {
        'call_type': 'video',
        'title': 'Aziz Karimov va yana 1 kishi',
        'participant_user_ids': ['u-client', 'u-yur'],
        'max_duration_minutes': 60,
      });
      expect(s.sessionId, 'call-9');
      expect(s.roomId, 'room-9');
      expect(s.isCaller, isTrue);
      expect(s.isVideo, isTrue);
      expect(s.url, 'wss://lk.example/livekit', reason: 'http(s) → ws(s)');
      expect(s.token, 'tok-9');
      expect(s.room, 'lk-9');
      expect(s.autoEnd, isFalse, reason: 'a meeting host is not hung up on by a decline or silence');
      expect(s.raw['quality_policy'], isA<Map<String, dynamic>>(), reason: 'policy reaches the call controller');
    });

    test('no LiveKit token in the answer → the host fetches a join-token', () async {
      final api = MeetingsFakeApi({
        'POST /secure-chats': (_) => {
          'room': {'id': 'room-7'},
        },
        'POST /secure-chats/room-7/calls': (_) => {'id': 'call-7'},
        'GET /secure-chats/room-7/calls/call-7/join-token': (_) => meetingCreds,
      });
      final s = await meetingsRepoWith(api).create(me: 'u-adv', participantIds: ['u-client'], title: 'T');
      expect(api.sent.last.path, '/secure-chats/room-7/calls/call-7/join-token');
      expect(s.canJoin, isTrue);
      expect(s.isCaller, isTrue);
      expect(s.token, 'lk-token');
    });

    test('402 → plan, 403 → forbidden, 405/501 → not switched on, the rest → other', () async {
      for (final (status, want) in [
        (402, MeetingCreateFailure.notEnabled),
        (403, MeetingCreateFailure.forbidden),
        (405, MeetingCreateFailure.unavailable),
        (501, MeetingCreateFailure.unavailable),
        (500, MeetingCreateFailure.other),
        (0, MeetingCreateFailure.other),
      ]) {
        final api = MeetingsFakeApi({
          'POST /secure-chats': (_) => {'id': 'room-1'},
          'POST /secure-chats/room-1/calls': (_) => ApiError(status),
        });
        Object? error;
        try {
          await meetingsRepoWith(api).create(me: 'u-adv', participantIds: ['u-client'], title: 'T');
        } catch (e) {
          error = e;
        }
        expect(meetingCreateFailureOf(error!), want, reason: 'HTTP $status');
      }
      // Xona yaratishning o'zi rad etilsa ham.
      final api = MeetingsFakeApi({'POST /secure-chats': (_) => ApiError(403)});
      await expectLater(
        meetingsRepoWith(api).create(me: 'u-adv', participantIds: ['u-client'], title: 'T'),
        throwsA(isA<ApiError>().having((e) => e.status, 'status', 403)),
      );
      expect(meetingCreateFailureOf(StateError('x')), MeetingCreateFailure.other);
    });
  });

  test('join: join-token for a non-member invitee; meeting session, no auto-end', () async {
    final api = MeetingsFakeApi({
      'GET /secure-chats/room-1/calls/call-1/join-token': (_) => {
        'url': 'wss://short.example',
        'token': 'short-tok',
        'room': 'short-room',
        'connection_hints': {'auto_quality': false},
      },
    });
    final s = await meetingsRepoWith(api)
        .join(roomId: 'room-1', callId: 'call-1', callType: 'audio', title: 'Uchrashuv');
    expect(api.sent.single.method, 'GET');
    expect(s.url, 'wss://short.example');
    expect(s.token, 'short-tok');
    expect(s.room, 'short-room');
    expect(s.callType, 'audio');
    expect(s.title, 'Uchrashuv');
    expect(s.isCaller, isFalse);
    expect(s.autoEnd, isFalse);
    expect(s.raw['connection_hints'], {'auto_quality': false});
  });

  test('list: GET /calls/invited', () async {
    final api = MeetingsFakeApi({
      'GET /calls/invited': (_) => {
        'items': [meetingJson('a'), meetingJson('b', status: 'invited', caller: 'u-op')],
      },
    });
    final list = await meetingsRepoWith(api).list();
    expect(list.map((m) => m.callId), ['call-a', 'call-b']);
  });
}
