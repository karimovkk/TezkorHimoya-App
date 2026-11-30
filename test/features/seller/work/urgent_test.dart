import 'package:flutter_test/flutter_test.dart';

import 'package:tezkor_himoya_app/features/seller/data/work/models/assigned_urgent.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/models/phone_gate.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/models/urgent_file.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/models/urgent_history_step.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/models/urgent_party.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/urgent_rules.dart';

Map<String, dynamic> _record({String status = 'scheduled', Map<String, dynamic> extra = const {}}) => {
  'id': 'ua-1',
  'service_kind': 'second_opinion_group',
  'status': status,
  'client': {
    'id': 'c-1',
    'name': 'Rustamov B.',
    'phone': '+998935554433',
    'phone_visible': false,
    'phone_hidden_reason': 'withheld',
  },
  'assigned_lawyer': {'user_id': 'l-1', 'name': 'Advokat A.'},
  'operator': {'id': 'op-1', 'name': 'Navbatchi'},
  'group_lawyers': [
    {'id': 'g-1', 'name': 'G1'},
    {'name': 'id siz'},
  ],
  'lifecycle': {
    'final_statuses': ['cancelled', 'completed', 'expired'],
  },
  'can_manage': false,
  'payload': {
    'work_id': 'LGT-20260928-C3A5DD71',
    'title': 'Ikkinchi fikr',
    'channel': 'video',
    'need': 'Hukmni qayta ko\'rish',
    'directions': ['iqtisodiy', "ma'muriy"],
    'requested_lawyer_count': 3,
    'price': '450000',
    'meeting_minutes': 30,
    'scheduled_at': '2026-11-14T09:00:00Z',
    'secure_chat_room_id': 'room-u1',
    'meeting_call_id': 'call-9',
    'call_id': 'call-old',
    'status_history': [
      {'from': 'open_pool', 'to': 'claimed', 'changed_at': '2026-11-13T08:00:00Z'},
    ],
    'files': [
      {'id': 'f1', 'name': 'hukm.pdf', 'url': '/urgent/files/f1'},
      '/uploads/x/scan.jpg',
    ],
    'voice_messages': [
      {'file_name': 'voice.webm', 'download_url': '/v/1', 'duration_seconds': 12},
    ],
    'meeting_note': 'Zoom emas',
    'result_summary': 'Xulosa',
    'next_action': 'Apellyatsiya',
    'call_channel': 'video',
    'sla_breached': 1,
  },
  'created_at': '2026-11-13T07:00:00Z',
  ...extra,
};

void main() {
  test('AssignedUrgent.fromJson: yuqori daraja va payload zaxiralari', () {
    final r = AssignedUrgent.fromJson(_record());
    expect(r.id, 'ua-1');
    expect(r.workId, 'LGT-20260928-C3A5DD71');
    expect(r.serviceKind, 'second_opinion_group');
    expect(r.serviceTitle, 'Ikkinchi fikr');
    expect(r.channel, 'video');
    expect(r.need, "Hukmni qayta ko'rish");
    expect(r.directions, ['iqtisodiy', "ma'muriy"]);
    expect(r.lawyerCount, 3);
    expect(r.clientName, 'Rustamov B.');
    expect(r.clientPhone, isEmpty, reason: 'phone_visible=false');
    expect(r.clientPhoneGate.hidden, isTrue);
    expect(r.assignedLawyerUserId, 'l-1');
    expect(r.operator!.name, 'Navbatchi');
    expect(r.groupLawyers.single.id, 'g-1');
    expect(r.finalStatuses, contains('completed'));
    expect(r.history.single.to, 'claimed');
    expect(r.files.length, 2);
    expect(r.files.last.name, 'scan.jpg');
    expect(r.voiceMessages.single.durationSeconds, 12);
    expect(r.scheduledAt, DateTime.utc(2026, 11, 14, 9));
    expect(r.secureChatRoomId, 'room-u1');
    expect(r.callId, 'call-9', reason: 'meeting_call_id afzal');
    expect(r.meetingNote, 'Zoom emas');
    expect(r.resultSummary, 'Xulosa');
    expect(r.nextAction, 'Apellyatsiya');
    expect(r.slaBreached, isTrue);
    expect(r.canManage, isFalse);
    expect(r.canView, isTrue);
  });

  test('AssignedUrgent: tekis mijoz maydonlari va record_id', () {
    final r = AssignedUrgent.fromJson({
      'record_id': 'r-2',
      'client_name': 'Mijoz',
      'client_phone': '+998901234567',
      'room_id': 'room-2',
      'call_id': 'c-2',
      'can_view': false,
    });
    expect(r.id, 'r-2');
    expect(r.clientName, 'Mijoz');
    expect(r.clientPhone, '+998901234567');
    expect(r.secureChatRoomId, 'room-2');
    expect(r.callId, 'c-2');
    expect(r.canView, isFalse);
  });

  test('UrgentParty, UrgentFile, UrgentHistoryStep', () {
    expect(UrgentParty.tryParse({'name': 'id siz'}), isNull);
    final p = UrgentParty.tryParse({'user_id': 'u1', 'name': ' Ali ', 'phone': '+998901', 'phone_visible': true})!;
    expect(p.id, 'u1');
    expect(p.name, 'Ali');
    expect(p.phone, '+998901');
    expect(UrgentFile.tryParse({}), isNull);
    expect(UrgentFile.tryParse({'path': '/a/b/c.pdf'})!.name, 'c.pdf');
    final h = UrgentHistoryStep.fromJson({'from': 'a', 'to': 'b', 'changed_at': '2026-11-13T00:00:00Z'});
    expect(h.at, DateTime.utc(2026, 11, 13));
  });

  test('PhoneGate: ota obyekt va payment_pending', () {
    final g = PhoneGate.of(
      [{}],
      [
        {'client_phone_hidden_reason': 'payment_pending'},
      ],
    );
    expect(g.hidden, isTrue);
    expect(g.waitsForConfirmation, isTrue);
    expect(g.phoneOf(['+998']), isEmpty);
    final open = PhoneGate.of([
      {'phone_visible': true},
    ]);
    expect(open.visible, isTrue);
    expect(open.phoneOf(['', 998901112233]), '998901112233');
    expect(PhoneGate.of([]).visible, isNull);
  });

  group('UrgentRules', () {
    test('sorted: jonli uchrashuv, vaqt, keyin yangisi; yakunlanganlar oxirida', () {
      final items = [
        AssignedUrgent.fromJson({'id': 'done', 'status': 'completed', 'created_at': '2026-11-13T10:00:00Z'}),
        AssignedUrgent.fromJson({'id': 'pool', 'status': 'open_pool'}),
        AssignedUrgent.fromJson({'id': 'late', 'status': 'scheduled', 'scheduled_at': '2026-11-15T10:00:00Z'}),
        AssignedUrgent.fromJson({'id': 'soon', 'status': 'scheduled', 'scheduled_at': '2026-11-14T10:00:00Z'}),
        AssignedUrgent.fromJson({'id': 'live', 'status': 'meeting_active'}),
        AssignedUrgent.fromJson({'id': 'odd', 'status': 'weird'}),
      ];
      expect(UrgentRules.sorted(items).map((r) => r.id), ['live', 'soon', 'late', 'pool', 'odd', 'done']);
    });

    test('joinable, upcoming, finished, canCompleteChat, stage, callType', () {
      final r = AssignedUrgent.fromJson(_record());
      expect(UrgentRules.joinable(r), isTrue);
      expect(UrgentRules.upcoming(r), isTrue);
      expect(UrgentRules.finished(r), isFalse);
      expect(UrgentRules.canCompleteChat(r), isTrue);
      expect(UrgentRules.stage(r), 'active');
      expect(UrgentRules.callType(r), 'video');
      final done = AssignedUrgent.fromJson(_record(status: 'expired'));
      expect(UrgentRules.finished(done), isTrue);
      expect(UrgentRules.stage(done), 'cancelled');
      expect(UrgentRules.finished(AssignedUrgent.fromJson({'status': 'completed'})), isTrue);
      expect(
        UrgentRules.callType(
          AssignedUrgent.fromJson({
            'payload': {'call_channel': 'audio'},
          }),
        ),
        'audio',
      );
    });

    test('areaOf: o\'zbekcha slug va apostrof', () {
      expect(UrgentRules.areaOf("ma'muriy"), 'administrative');
      expect(UrgentRules.areaOf('Jinoiy'), 'criminal');
      expect(UrgentRules.areaOf('ytx'), isNull);
    });
  });

  test('2026-11-23: owner (free / mine / others), search and the kinds list', () {
    AssignedUrgent r(Map<String, dynamic> extra) =>
        AssignedUrgent.fromJson({'id': 'x', 'status': 'claimed', 'service_kind': 'chat_consultation', ...extra});
    expect(UrgentRules.owner(r({}), 'me'), 'free');
    expect(UrgentRules.owner(r({'claimed_by_user_id': 'me'}), 'me'), 'mine');
    expect(UrgentRules.owner(r({'assigned_lawyer_user_id': 'me'}), 'me'), 'mine');
    expect(UrgentRules.owner(r({'claimed_by_user_id': 'other'}), 'me'), 'others');
    expect(UrgentRules.owner(r({'claimed_by_user_id': 'other'}), ''), 'others');
    final q = r({
      'client_name': 'Bobur Rasulov',
      'payload': {'work_id': 'LGT-7', 'need': "Ish joyidan bo'shatishdi"},
    });
    expect(UrgentRules.matches(q, 'Chat konsultatsiya', 'bobur'), isTrue);
    expect(UrgentRules.matches(q, '', 'lgt-7'), isTrue);
    expect(UrgentRules.matches(q, '', 'boshatishdi'), isTrue, reason: 'apostrophes ignored');
    expect(UrgentRules.matches(q, 'Chat konsultatsiya', 'konsultatsiya'), isTrue, reason: 'the kind name too');
    expect(UrgentRules.matches(q, '', 'aliment'), isFalse);
    expect(UrgentRules.kinds, hasLength(6));
  });
}
