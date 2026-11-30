import 'package:flutter_test/flutter_test.dart';
import 'package:tezkor_himoya_app/features/calls/data/models/call_info.dart';
import 'package:tezkor_himoya_app/features/calls/data/models/incoming_call.dart';
import 'package:tezkor_himoya_app/features/calls/data/models/invited_call.dart';
import 'package:tezkor_himoya_app/features/calls/logic/ring_rules.dart';

/// `/ws/users/me` dagi `call.incoming` hodisasi (web IncomingCallWatcher
/// o'qiydigan shakl).
Map<String, dynamic> _ring({
  String event = 'call.incoming',
  String callStatus = 'active',
  String myStatus = 'invited',
  String caller = 'u-adv',
  String? callerName,
}) => {
  'event': event,
  'room_id': 'room-1',
  'call_id': 'call-1',
  'caller_user_id': caller,
  'caller_name': ?callerName,
  'call': {
    'id': 'call-1',
    'room_id': 'room-1',
    'status': callStatus,
    'call_type': 'audio',
    'participants': [
      {'user_id': 'u-adv', 'status': 'host', 'role': 'host', 'name': 'Dilshod Rahimov'},
      {'user_id': 'me', 'status': myStatus, 'role': 'participant', 'name': 'Aziz'},
    ],
  },
};

void main() {
  group('IncomingCall.fromJson', () {
    test('socket event: ids, type from call, caller name from the host participant', () {
      final c = IncomingCall.fromJson(_ring());
      expect(c.roomId, 'room-1');
      expect(c.callId, 'call-1');
      expect(c.callType, 'audio');
      expect(c.isVideo, isFalse);
      expect(c.callerUserId, 'u-adv');
      expect(c.callerName, 'Dilshod Rahimov');
      expect(c.isValid, isTrue);
    });

    test('explicit caller_name wins; unknown call_type means video', () {
      final c = IncomingCall.fromJson({
        'call_id': 'c2',
        'room_id': 'r2',
        'caller_name': 'Operator',
        'call': {'call_type': 'video'},
      });
      expect(c.callerName, 'Operator');
      expect(c.callType, 'video');
      expect(IncomingCall.fromJson({'call_id': 'c', 'room_id': 'r', 'call_type': 'screen'}).callType, 'video');
    });

    test('/calls/invited row and payload round-trip', () {
      final row = IncomingCall.fromJson({
        'room_id': 'room-9',
        'id': 'call-9',
        'call_type': 'video',
        'title': 'Tezkor advokat uchrashuvi',
        'caller_name': 'Navbatchi operator',
        'status': 'invited',
        'call_status': 'active',
      });
      expect(row.callId, 'call-9');
      expect(row.title, 'Tezkor advokat uchrashuvi');

      final back = IncomingCall.fromJson(row.copyWith(isMeeting: true).toPayload());
      expect(back, row);
      expect(back.isMeeting, isTrue);
      expect(back.callerName, 'Navbatchi operator');
      expect(back.title, 'Tezkor advokat uchrashuvi');
      expect(IncomingCall.fromJson(const {}).isValid, isFalse);
    });
  });

  group('InvitedCall.fromJson', () {
    test('call_id|id and call_status|status fallbacks', () {
      final a = InvitedCall.fromJson({
        'room_id': 'room-1',
        'call_id': 'call-1',
        'call_type': 'audio',
        'title': 'Uchrashuv',
        'caller_name': 'Operator',
        'status': 'invited',
        'call_status': 'active',
        'auto_end_at': '2026-11-13T10:30:00Z',
      });
      expect(a.isPending, isTrue);
      expect(a.callType, 'audio');
      expect(a.autoEndAt, DateTime.utc(2026, 11, 13, 10, 30));

      final b = InvitedCall.fromJson({'room_id': 'r', 'id': 'c', 'status': 'joined', 'call_type': 'meeting'});
      expect(b.callId, 'c');
      expect(b.callStatus, 'joined');
      expect(b.callType, 'video');
      expect(b.isPending, isFalse);
      expect(b.callerUserId, '');
    });

    test('caller_user_id and the ring built from a row (kind from GET call)', () {
      final row = InvitedCall.fromJson({
        'room_id': 'room-1',
        'call_id': 'call-1',
        'call_type': 'audio',
        'title': 'Uchrashuv',
        'caller_name': 'Operator',
        'caller_user_id': ' u-op ',
        'status': 'invited',
        'call_status': 'active',
      });
      expect(row.callerUserId, 'u-op');

      final ring = IncomingCall.fromInvite(row, isMeeting: true);
      expect(ring, const IncomingCall(roomId: 'room-1', callId: 'call-1', callType: 'audio'));
      expect(ring.callerName, 'Operator');
      expect(ring.callerUserId, 'u-op');
      expect(ring.title, 'Uchrashuv');
      expect(ring.isMeeting, isTrue);
      expect(IncomingCall.fromInvite(row).isMeeting, isFalse);
      expect(IncomingCall.fromJson(ring.toPayload()).isMeeting, isTrue, reason: 'router payload saqlaydi');
    });
  });

  group('RingRules', () {
    test('rings for a live invite; a two-person invite is a call, a group invite is a meeting', () {
      // Ilova chat qo'ng'irog'ida suhbatdoshni taklif qiladi (participant_user_ids):
      // "men invited" yolg'iz uchrashuv belgisi emas — "Audio qo'ng'iroq", "Xabar" bilan.
      final c = RingRules.fromRingEvent(_ring(), 'me')!;
      expect(c.callId, 'call-1');
      expect(c.isMeeting, isFalse);
      expect(RingRules.fromRingEvent(_ring(event: 'call.invited'), 'me'), isNotNull);

      final group = _ring();
      ((group['call'] as Map<String, dynamic>)['participants'] as List).add({
        'user_id': 'u-other',
        'status': 'invited',
        'role': 'participant',
      });
      expect(RingRules.fromRingEvent(group, 'me')!.isMeeting, isTrue);
    });

    test('a call the backend reports as ringing (or with no status) rings too — like the chat card', () {
      expect(RingRules.fromRingEvent(_ring(callStatus: 'ringing'), 'me'), isNotNull);
      expect(RingRules.fromRingEvent(_ring(callStatus: 'RINGING'), 'me'), isNotNull);
      final noStatus = _ring();
      (noStatus['call'] as Map<String, dynamic>).remove('status');
      expect(RingRules.fromRingEvent(noStatus, 'me'), isNotNull);
      for (final s in ['ended', 'cancelled', 'expired', 'completed', 'missed', 'scheduled']) {
        expect(RingRules.fromRingEvent(_ring(callStatus: s), 'me'), isNull, reason: s);
      }
      InvitedCall row(String callStatus) =>
          InvitedCall.fromJson({'room_id': 'r', 'call_id': 'c', 'status': 'invited', 'call_status': callStatus});
      expect(row('active').isPending, isTrue);
      expect(row('ringing').isPending, isTrue);
      expect(row('ended').isPending, isFalse);
    });

    test('hintOf: indirect signs of a room call that did not invite me', () {
      Map<String, dynamic> message({String sender = 'u-adv', String type = 'call', Object? content, Object? meta}) => {
        'event': 'secure_chat.message_created',
        'room_id': 'room-1',
        'message': {
          'id': 'm1',
          'sender_user_id': sender,
          'message_type': type,
          'content': content ?? '/secure-chats/room-1/calls/call-7/join',
          'meta': ?meta,
        },
      };
      expect(RingRules.hintOf(message(), 'me'), (roomId: 'room-1', callId: 'call-7'));
      // `data` ichida kelgan kadr ham; havola matn ichida bo'lsa ham.
      expect(
        RingRules.hintOf({
          'event': 'secure_chat.message_created',
          'data': {
            'room_id': 'room-1',
            'message': {
              'sender_id': 'u-adv',
              'message_type': 'text',
              'filtered_content': 'Video qo‘ng‘iroq: /secure-chats/room-1/calls/call-8/join',
            },
          },
        }, 'me'),
        (roomId: 'room-1', callId: 'call-8'),
      );
      // Havolasiz qo'ng'iroq qatori — meta.call_id va xona.
      expect(RingRules.hintOf(message(content: '', meta: {'call_id': 'call-9'}), 'me'), (
        roomId: 'room-1',
        callId: 'call-9',
      ));
      expect(RingRules.hintOf(message(sender: 'me'), 'me'), isNull, reason: 'o‘zim boshlagan');
      expect(RingRules.hintOf(message(type: 'text', content: 'Salom'), 'me'), isNull);
      expect(RingRules.hintOf(message(), ''), isNull);

      expect(
        RingRules.hintOf({
          'event': 'call.created',
          'room_id': 'room-1',
          'call': {'id': 'call-3', 'caller_user_id': 'u-adv'},
        }, 'me'),
        (roomId: 'room-1', callId: 'call-3'),
      );
      expect(
        RingRules.hintOf({
          'event': 'call.created',
          'room_id': 'room-1',
          'call_id': 'call-3',
          'caller_user_id': 'me',
        }, 'me'),
        isNull,
      );
      expect(
        RingRules.hintOf({
          'event': 'call.participant_invited',
          'call_id': 'call-4',
          'participant': {'user_id': 'me'},
          'call': {'room_id': 'room-1'},
        }, 'me'),
        (roomId: 'room-1', callId: 'call-4'),
      );
      expect(
        RingRules.hintOf({'event': 'call.participant_invited', 'call_id': 'c', 'room_id': 'r', 'user_id': 'x'}, 'me'),
        isNull,
      );
      expect(
        RingRules.hintOf({
          'event': 'notification.created',
          'notification': {
            'data': {'event': 'meeting_invite', 'room_id': 'room-1', 'call_id': 'call-5'},
          },
        }, 'me'),
        (roomId: 'room-1', callId: 'call-5'),
      );
      expect(RingRules.hintOf({'event': 'call.ended', 'call_id': 'c', 'room_id': 'r'}, 'me'), isNull);
    });

    test('fromCallInfo: a live, fresh call someone else started and I have not answered', () {
      final now = DateTime.utc(2026, 11, 21, 15);
      CallInfo info({
        String status = 'active',
        String? mine,
        DateTime? started,
        String caller = 'u-adv',
        List<Map<String, dynamic>> extra = const [],
        String? ended,
      }) => CallInfo.fromJson({
        'id': 'call-7',
        'room_id': 'room-1',
        'caller_user_id': caller,
        'call_type': 'audio',
        'title': 'Audio qo‘ng‘iroq',
        'status': status,
        'started_at': (started ?? now.subtract(const Duration(seconds: 5))).toIso8601String(),
        'ended_at': ?ended,
        'participants': [
          {'user_id': caller, 'status': 'host', 'role': 'host', 'name': 'Dilshod Rahimov'},
          if (mine != null) {'user_id': 'me', 'status': mine},
          ...extra,
        ],
      });
      IncomingCall? ring(CallInfo i) => RingRules.fromCallInfo(i, 'me', roomId: 'room-1', callId: 'call-7', now: now);

      final c = ring(info())!;
      expect(
        (c.roomId, c.callId, c.callType, c.callerName, c.callerUserId),
        ('room-1', 'call-7', 'audio', 'Dilshod Rahimov', 'u-adv'),
      );
      expect(c.isMeeting, isFalse);
      expect(ring(info(status: 'ringing', mine: 'invited')), isNotNull);
      expect(
        ring(
          info(
            mine: 'invited',
            extra: [
              {'user_id': 'u-3', 'status': 'invited'},
            ],
          ),
        )!.isMeeting,
        isTrue,
      );
      expect(ring(info(status: 'ended')), isNull);
      expect(ring(info(ended: now.toIso8601String())), isNull);
      expect(ring(info(caller: 'me')), isNull, reason: 'o‘zim boshlagan');
      for (final s in ['joined', 'declined', 'left', 'host']) {
        expect(ring(info(mine: s)), isNull, reason: s);
      }
      // Qo'ng'iroq boshqaga qaratilgan: men ro'yxatda yo'qman, chaqiruvchi esa
      // xonaning boshqa a'zosini taklif qilgan — menga jiringlamaydi.
      expect(
        ring(
          info(
            extra: [
              {'user_id': 'u-3', 'status': 'invited'},
            ],
          ),
        ),
        isNull,
        reason: 'boshqaga taklif',
      );
      // Taklifsiz qo'ng'iroqqa boshqasi allaqachon qo'shilgan (guruh) — menga ham.
      expect(
        ring(
          info(
            extra: [
              {'user_id': 'u-3', 'status': 'joined'},
            ],
          ),
        ),
        isNotNull,
        reason: 'taklifsiz, boshqasi qo‘shilgan',
      );
      expect(ring(info(started: now.subtract(const Duration(minutes: 3)))), isNull, reason: 'eski');
      expect(ring(info(started: now.add(const Duration(minutes: 1)))), isNotNull, reason: 'soat farqi');
      expect(
        RingRules.fromCallInfo(info(), 'me', roomId: 'room-1', callId: 'other', now: now),
        isNull,
        reason: 'boshqa qo‘ng‘iroq',
      );
    });

    test('never rings for my own call, a finished call or one I am already in', () {
      expect(RingRules.fromRingEvent(_ring(caller: 'me'), 'me'), isNull);
      expect(RingRules.fromRingEvent(_ring(callStatus: 'ended'), 'me'), isNull);
      for (final s in ['host', 'joined', 'left', 'declined', 'removed']) {
        expect(RingRules.fromRingEvent(_ring(myStatus: s), 'me'), isNull, reason: s);
      }
      expect(RingRules.fromRingEvent({'event': 'call.incoming', 'call_id': 'x'}, 'me'), isNull);
      expect(RingRules.fromRingEvent(_ring(event: 'call.updated'), 'me'), isNull);
    });

    test('chat call (not in participants) rings as a call, not a meeting', () {
      final e = _ring();
      (e['call'] as Map<String, dynamic>)['participants'] = <Map<String, dynamic>>[];
      final c = RingRules.fromRingEvent(e, 'me')!;
      expect(c.isMeeting, isFalse);
    });

    test('settle: call over or my status moved on', () {
      expect(RingRules.done('ended', 'invited'), isTrue);
      expect(RingRules.done('active', 'invited'), isFalse);
      expect(RingRules.done('active', ''), isFalse);
      expect(RingRules.done('active', 'joined'), isTrue);
      expect(RingRules.done('active', 'joined', resume: true), isFalse);
      expect(RingRules.done('active', 'left', resume: true), isTrue);

      expect(RingRules.eventDone({'event': 'call.ended'}, 'me'), isTrue);
      expect(RingRules.eventDone(_ring(event: 'call.participant_updated', myStatus: 'declined'), 'me'), isTrue);
      expect(RingRules.eventDone(_ring(event: 'call.participant_updated'), 'me'), isFalse);
      expect(
        RingRules.eventDone({
          'event': 'call.participant_joined',
          'call_id': 'call-1',
          'participant_user_id': 'me',
        }, 'me'),
        isTrue,
      );
      expect(RingRules.eventDone({'event': 'call.updated', 'status': 'cancelled'}, 'me'), isTrue);
      // `call.participant_*`: tepadagi `status` — qatnashchiniki. Uchrashuvda
      // boshqasining "missed" i MENING jiringlashimni yopmaydi.
      expect(
        RingRules.eventDone({
          'event': 'call.participant_updated',
          'call_id': 'call-1',
          'participant_user_id': 'u-other',
          'status': 'missed',
          'call': {'id': 'call-1', 'status': 'active'},
        }, 'me'),
        isFalse,
      );
      expect(
        RingRules.eventDone({
          'event': 'call.participant_updated',
          'call_id': 'call-1',
          'participant_user_id': 'u-other',
          'status': 'missed',
        }, 'me'),
        isFalse,
      );
      // O'z qatorim (participant obyekti yoki tepadagi `status`) — hal qiladi.
      expect(
        RingRules.eventDone({
          'event': 'call.participant_updated',
          'call_id': 'call-1',
          'participant': {'user_id': 'me', 'status': 'declined'},
        }, 'me'),
        isTrue,
      );
      final mineMissed = {
        'event': 'call.participant_updated',
        'call_id': 'call-1',
        'participant_user_id': 'me',
        'status': 'missed',
      };
      expect(RingRules.eventDone(mineMissed, 'me'), isTrue);
      // Backend 60 s da taklifimni `missed` deb yopadi (MOBILE §7.3) — javobsiz, vaqt tugagan.
      expect(RingRules.eventEndReason(mineMissed, 'me'), RingEndReason.missed);
      // Qo'ng'iroqning o'zi tugagan (`call.status`) — `participant_*` da ham.
      expect(
        RingRules.eventDone({
          'event': 'call.participant_left',
          'call_id': 'call-1',
          'participant_user_id': 'u-other',
          'call': {'id': 'call-1', 'status': 'ended'},
        }, 'me'),
        isTrue,
      );
      expect(
        RingRules.eventCallId({
          'call': {'id': 'nested'},
        }),
        'nested',
      );
    });

    test('inviteDone: a /calls/invited row that no longer waits for me', () {
      InvitedCall row(String status, String callStatus) =>
          InvitedCall.fromJson({'room_id': 'r', 'call_id': 'c', 'status': status, 'call_status': callStatus});
      expect(RingRules.inviteDone(row('invited', 'active')), isFalse);
      expect(RingRules.inviteDone(row('invited', 'scheduled')), isFalse);
      for (final s in ['joined', 'declined', 'left', 'removed']) {
        expect(RingRules.inviteDone(row(s, 'active')), isTrue, reason: s);
      }
      for (final s in ['ended', 'cancelled', 'expired', 'completed', 'missed']) {
        expect(RingRules.inviteDone(row('invited', s)), isTrue, reason: s);
      }
    });

    test('invitedIn: a meeting when GET call lists me as invited; a chat call does not list me', () {
      CallInfo info(List<Map<String, dynamic>> parts) =>
          CallInfo.fromJson({'id': 'c', 'room_id': 'r', 'status': 'active', 'participants': parts});
      final host = {'user_id': 'u-adv', 'status': 'host', 'role': 'host'};
      expect(
        RingRules.invitedIn(
          info([
            host,
            {'user_id': 'me', 'status': 'invited'},
          ]),
          'me',
        ),
        isTrue,
      );
      expect(RingRules.invitedIn(info([host]), 'me'), isFalse);
      expect(
        RingRules.invitedIn(
          info([
            host,
            {'user_id': 'me', 'status': 'joined'},
          ]),
          'me',
        ),
        isFalse,
      );
      expect(
        RingRules.invitedIn(
          info([
            {'user_id': '', 'status': 'invited'},
          ]),
          '',
        ),
        isFalse,
      );
    });

    test('meetingOf: invited AND someone besides me and the caller (a group); 1:1 invites are calls', () {
      CallInfo info(List<Map<String, dynamic>> parts, {String caller = 'u-adv'}) => CallInfo.fromJson({
        'id': 'c',
        'room_id': 'r',
        'status': 'active',
        'caller_user_id': caller,
        'participants': parts,
      });
      const host = {'user_id': 'u-adv', 'status': 'host', 'role': 'host'};
      const meInvited = {'user_id': 'me', 'status': 'invited'};
      expect(RingRules.meetingOf(info([host, meInvited]), 'me'), isFalse, reason: 'chat qo‘ng‘irog‘i');
      expect(
        RingRules.meetingOf(
          info([
            host,
            meInvited,
            {'user_id': 'u-3', 'status': 'invited'},
          ]),
          'me',
        ),
        isTrue,
      );
      expect(
        RingRules.meetingOf(
          info([
            host,
            {'user_id': 'u-3', 'status': 'joined'},
          ]),
          'me',
        ),
        isFalse,
        reason: 'men taklif qilinmaganman',
      );
      // Chaqiruvchi ID siz — tashkilotchi qatori hisobga olinmaydi.
      expect(RingRules.meetingOf(info([host, meInvited], caller: ''), 'me'), isFalse);
    });
  });

  group('kind, caller picture and support calls', () {
    test('payload round-trip keeps support/meet/chat and a safe caller picture', () {
      const support = IncomingCall(
        roomId: 'r',
        callId: 'c',
        callType: 'audio',
        isSupport: true,
        callerAvatarUrl: 'https://cdn.example/a.png',
      );
      expect(support.kind, 'support');
      final back = IncomingCall.fromJson(support.toPayload());
      expect(back.isSupport, isTrue);
      expect(back.isMeeting, isFalse);
      expect(back.callerAvatarUrl, 'https://cdn.example/a.png');
      expect(const IncomingCall(roomId: 'r', callId: 'c', callType: 'audio').kind, 'chat');
      expect(const IncomingCall(roomId: 'r', callId: 'c', callType: 'audio', isMeeting: true).kind, 'meet');

      // Begona sxema tashlanadi; nisbiy yo'l — API manzili.
      expect(
        IncomingCall.fromJson({'call_id': 'c', 'room_id': 'r', 'caller_avatar_url': 'javascript:x'}).callerAvatarUrl,
        '',
      );
      expect(
        IncomingCall.fromJson({'call_id': 'c', 'room_id': 'r', 'caller_avatar_url': '/media/a.png'}).callerAvatarUrl,
        endsWith('/media/a.png'),
      );
    });

    test('a socket ring takes the host picture', () {
      final e = _ring();
      ((e['call'] as Map<String, dynamic>)['participants'] as List)[0]['avatar_url'] = 'https://cdn.example/h.png';
      expect(RingRules.fromRingEvent(e, 'me')!.callerAvatarUrl, 'https://cdn.example/h.png');
    });

    test('support.call_created: message.call, plain call, nested in notification.created; not my own, not over', () {
      final direct = RingRules.fromSupportEvent({
        'event': 'support.call_created',
        'operator_name': 'Operator Ali',
        'message': {
          'call_id': 'c1',
          'room_id': 'r1',
          'call': {'id': 'c1', 'room_id': 'r1', 'call_type': 'video', 'title': 'Yordam', 'status': 'active'},
        },
      }, 'me')!;
      expect(direct.callId, 'c1');
      expect(direct.roomId, 'r1');
      expect(direct.isVideo, isTrue);
      expect(direct.isSupport, isTrue);
      expect(direct.callerName, 'Operator Ali');
      expect(direct.title, 'Yordam');

      final plain = RingRules.fromSupportEvent({
        'event': 'support.call_created',
        'call': {'id': 'c2', 'room_id': 'r2'},
      }, 'me')!;
      expect(plain.callId, 'c2');
      expect(plain.isVideo, isFalse);

      final nested = RingRules.fromSupportEvent({
        'event': 'notification.created',
        'notification': {
          'meta': {'event': 'support.call_created', 'call_id': 'c3', 'room_id': 'r3'},
        },
      }, 'me')!;
      expect(nested.callId, 'c3');

      expect(
        RingRules.fromSupportEvent({
          'event': 'support.call_created',
          'sender_user_id': 'me',
          'call': {'id': 'c', 'room_id': 'r'},
        }, 'me'),
        isNull,
      );
      expect(
        RingRules.fromSupportEvent({
          'event': 'support.call_created',
          'call': {'id': 'c', 'room_id': 'r', 'status': 'ended'},
        }, 'me'),
        isNull,
      );
      expect(RingRules.fromSupportEvent({'event': 'support.call_created', 'call_id': 'c'}, 'me'), isNull);
      expect(
        RingRules.fromSupportEvent({'event': 'support.ticket_message', 'call_id': 'c', 'room_id': 'r'}, 'me'),
        isNull,
      );
      expect(
        RingRules.fromSupportEvent({
          'event': 'notification.created',
          'notification': {
            'data': {'event': 'payment_paid'},
          },
        }, 'me'),
        isNull,
      );
    });
  });

  group('why a ring ended', () {
    test('my own row first (answered / declined elsewhere), then the call (missed)', () {
      expect(RingRules.endReason('active', 'joined'), RingEndReason.answeredElsewhere);
      expect(RingRules.endReason('ended', 'joined'), RingEndReason.answeredElsewhere);
      expect(RingRules.endReason('active', 'left'), RingEndReason.answeredElsewhere);
      expect(RingRules.endReason('active', 'declined'), RingEndReason.declinedElsewhere);
      expect(RingRules.endReason('active', 'removed'), RingEndReason.gone);
      for (final over in ['ended', 'cancelled', 'expired', 'completed', 'missed']) {
        expect(RingRules.endReason(over, 'invited'), RingEndReason.cancelled, reason: over);
        expect(RingRules.endReason(over, ''), RingEndReason.cancelled, reason: over);
      }
      expect(RingRules.endReason('active', 'invited'), RingEndReason.gone);
    });

    test('events and /calls/invited rows', () {
      expect(RingRules.eventEndReason({'event': 'call.ended', 'call_id': 'call-1'}, 'me'), RingEndReason.cancelled);
      expect(
        RingRules.eventEndReason(_ring(event: 'call.participant_updated', myStatus: 'declined'), 'me'),
        RingEndReason.declinedElsewhere,
      );
      expect(
        RingRules.eventEndReason({
          'event': 'call.participant_joined',
          'call_id': 'call-1',
          'participant_user_id': 'me',
        }, 'me'),
        RingEndReason.answeredElsewhere,
      );
      expect(RingRules.eventEndReason({'event': 'call.updated', 'status': 'cancelled'}, 'me'), RingEndReason.cancelled);

      InvitedCall row(String status, String callStatus) =>
          InvitedCall.fromJson({'room_id': 'r', 'call_id': 'c', 'status': status, 'call_status': callStatus});
      expect(RingRules.inviteEndReason(row('joined', 'active')), RingEndReason.answeredElsewhere);
      expect(RingRules.inviteEndReason(row('declined', 'active')), RingEndReason.declinedElsewhere);
      expect(RingRules.inviteEndReason(row('invited', 'ended')), RingEndReason.cancelled);
    });

    test('a missed call is a timeout or a call that ended unanswered', () {
      expect(RingEndReason.missed.isMissed, isTrue);
      expect(RingEndReason.cancelled.isMissed, isTrue);
      for (final r in [
        RingEndReason.accepted,
        RingEndReason.declined,
        RingEndReason.answeredElsewhere,
        RingEndReason.declinedElsewhere,
        RingEndReason.gone,
      ]) {
        expect(r.isMissed, isFalse, reason: r.name);
      }
      expect(RingRules.ringTimeout, const Duration(seconds: 60));
      expect(RingRules.declinedShow, const Duration(seconds: 2));
    });
  });
}
