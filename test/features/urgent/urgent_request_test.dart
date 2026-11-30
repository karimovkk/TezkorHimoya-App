import 'package:flutter_test/flutter_test.dart';
import 'package:tezkor_himoya_app/features/urgent/data/models/phone_gate.dart';
import 'package:tezkor_himoya_app/features/urgent/data/models/urgent_attachment.dart';
import 'package:tezkor_himoya_app/features/urgent/data/models/urgent_eligible_source.dart';
import 'package:tezkor_himoya_app/features/urgent/data/models/urgent_lifecycle.dart';
import 'package:tezkor_himoya_app/features/urgent/data/models/urgent_person.dart';
import 'package:tezkor_himoya_app/features/urgent/data/models/urgent_rating.dart';
import 'package:tezkor_himoya_app/features/urgent/data/models/urgent_request.dart';
import 'package:tezkor_himoya_app/features/urgent/data/models/urgent_status_change.dart';

/// Production'dagi express so'rov shakli (report: "Record keys" va web
/// `normUrgentRequest`): odamlar top-level'da, qolgani `payload` ichida.
Map<String, dynamic> _expressRecord() => {
  'id': '6f0c1d2e-0d4b-4c51-9a33-1f2e3d4c5b6a',
  'work_id': 'LGT-20260928-224E46AF',
  'service_kind': 'express_video_consultation',
  'title': 'Express videokonsultatsiya',
  'status': 'meeting_active',
  'client': {
    'id': 'u-client',
    'name': 'Aziz Karimov 3f2a9c1d',
    'phone': '+998901234567',
    'role': 'client',
    'lexgo_id': 'LG-100',
  },
  'assigned_lawyer': {
    'user_id': 'u-adv',
    'name': 'Dilshod Rahimov',
    'phone': '+998907654321',
    'phone_visible': false,
    'phone_hidden_reason': 'not_yet',
  },
  'group_lawyers': [
    {'id': 'u-g1', 'name': 'Ali Valiyev'},
    {'name': 'no id — dropped'},
  ],
  'lifecycle': {
    'next_statuses': ['completed', 'cancelled'],
    'active_statuses': ['meeting_active'],
    'final_statuses': ['completed', 'cancelled', 'expired'],
  },
  'rating': {'deadline_at': null, 'available': false, 'submitted': false},
  'can_view': true,
  'created_at': '2026-09-28T08:59:00.123456+00:00',
  'payload': {
    'need': '  Hibsga olishdi, yordam kerak  ',
    'directions': ['jinoiy', ''],
    'secure_chat_room_id': 'room-1',
    'meeting_call_id': 'call-9',
    'call_id': 'call-old',
    'call_status': 'calling',
    'call_channel': 'audio',
    'assignment_mode': 'direct_on_duty_call',
    'immediate_call': true,
    'meeting_minutes': 30,
    'sla_breached': false,
    'source': 'callcenter_assist',
    'status_history': [
      {'from': '', 'to': 'meeting_active', 'changed_by_user_id': 'u-client', 'changed_at': '2026-09-28T09:00:00Z'},
    ],
    'files': [
      '/uploads/a.pdf',
      {
        'file_url': '/files/b.png',
        'file_name': 'b.png',
        'file_size': 2048,
        'mime_type': 'image/png',
        'created_at': '2026-09-28T09:00:00Z',
      },
      {'note': 'nothing usable'},
    ],
    'voice_messages': [
      {'download_url': '/files/v.ogg', 'duration': 12},
    ],
    'result_files': [
      {'path': '/files/result.docx', 'title': 'Xulosa'},
    ],
    'group_lawyer_user_ids': ['u-g1', 'u-g2'],
    'second_opinion_eligible_sources': [
      {
        'type': 'order',
        'id': 'o1',
        'status': 'completed',
        'service_title': 'Konsultatsiya',
        'document_type': 'doc',
        'created_at': '2026-09-01T10:00:00Z',
      },
    ],
  },
};

void main() {
  group('UrgentRequest.fromJson', () {
    test('reads top-level first, then payload, with every fallback key', () {
      final r = UrgentRequest.fromJson(_expressRecord());
      expect(r.id, '6f0c1d2e-0d4b-4c51-9a33-1f2e3d4c5b6a');
      expect(r.workId, 'LGT-20260928-224E46AF');
      expect(r.serviceKind, 'express_video_consultation');
      expect(r.serviceTitle, 'Express videokonsultatsiya');
      expect(r.status, 'meeting_active');
      expect(r.need, 'Hibsga olishdi, yordam kerak');
      expect(r.directions, ['jinoiy']);
      expect(r.meetingMinutes, 30);
      expect(r.secureChatRoomId, 'room-1');
      // payload.meeting_call_id afzal.
      expect(r.callId, 'call-9');
      expect(r.directCallId, 'call-old');
      // Alohida operator uchrashuvi (`meeting_call_id` boshqa) — mijoz qatnashchi.
      expect(r.joinsAsCaller, isFalse);
      expect(r.callStatus, 'calling');
      expect(r.callChannel, 'audio');
      expect(r.joinsAsAudio, isTrue);
      expect(r.assignmentMode, 'direct_on_duty_call');
      expect(r.immediateCall, isTrue);
      expect(r.viaOperator, isTrue);
      expect(r.canView, isTrue);
      expect(r.canManage, isFalse);
      expect(r.createdAt, DateTime.utc(2026, 9, 28, 8, 59, 0, 123, 456));
    });

    test('people: id/user_id, name cleanup and phone gating', () {
      final r = UrgentRequest.fromJson(_expressRecord());
      expect(r.client?.id, 'u-client');
      expect(r.clientUserId, 'u-client');
      expect(r.clientName, 'Aziz Karimov');
      expect(r.clientPhone, '+998901234567');
      expect(r.assignedLawyer?.id, 'u-adv');
      expect(r.assignedLawyerName, 'Dilshod Rahimov');
      expect(r.assignedLawyer?.phone, '');
      expect(r.assignedLawyer?.phoneVisible, isFalse);
      expect(r.assignedLawyer?.phoneHiddenReason, 'not_yet');
      expect(r.groupLawyers.map((g) => g.id), ['u-g1']);
      expect(r.groupLawyerUserIds, ['u-g1', 'u-g2']);
    });

    test('flat id fallbacks and the client phone gate on the record', () {
      final r = UrgentRequest.fromJson({
        'record_id': 'r-2',
        'payload': {
          'service_title': 'Chat orqali konsultatsiya',
          'description': 'Ijara shartnomasi bo\'yicha savol',
          'requested_lawyer_count': 4,
          'lawyer_count': 9,
          'room_id': 'room-2',
          'call_id': 'c-2',
          'client_user_id': 'u-c',
          'client_name': 'Mijoz',
          'client_phone': '+998900000000',
          'client_phone_visible': false,
          'assigned_lawyer_user_id': 'u-a',
          'assigned_lawyer_name': 'Advokat',
          'summary': 'Natija matni',
          'note': 'Izoh',
          'support_ticket_id': 'T-1',
          'lawyer_user_ids': ['x'],
          'scheduled_at': '2026-10-01 10:00:00',
        },
      });
      expect(r.id, 'r-2');
      expect(r.serviceTitle, 'Chat orqali konsultatsiya');
      expect(r.need, "Ijara shartnomasi bo'yicha savol");
      expect(r.lawyerCount, 4);
      expect(r.secureChatRoomId, 'room-2');
      expect(r.callId, 'c-2');
      expect(r.clientUserId, 'u-c');
      expect(r.clientName, 'Mijoz');
      expect(r.clientPhone, '');
      expect(r.clientPhoneVisible, isFalse);
      expect(r.assignedLawyerUserId, 'u-a');
      expect(r.assignedLawyerName, 'Advokat');
      expect(r.resultSummary, 'Natija matni');
      expect(r.meetingNote, 'Izoh');
      expect(r.note, 'Izoh');
      expect(r.viaOperator, isTrue);
      expect(r.groupLawyerUserIds, ['x']);
      expect(r.scheduledAt, DateTime.utc(2026, 10, 1, 10));
      expect(r.canView, isTrue);
    });

    test('lifecycle, stage and actions', () {
      final r = UrgentRequest.fromJson(_expressRecord());
      expect(r.nextStatuses, ['completed', 'cancelled']);
      expect(r.finalStatuses, ['completed', 'cancelled', 'expired']);
      expect(r.stage, UrgentStage.active);
      expect(r.isFinal, isFalse);
      expect(r.canCancel, isTrue);
      expect(r.canJoinMeeting, isTrue);

      final done = UrgentRequest.fromJson({
        'id': 'x',
        'status': 'completed',
        'payload': {'room_id': 'r', 'call_id': 'c'},
      });
      expect(done.stage, UrgentStage.completed);
      expect(done.isFinal, isTrue);
      expect(done.canCancel, isFalse);
      expect(done.canJoinMeeting, isFalse);
      expect(UrgentRequest.fromJson({'status': 'expired'}).stage, UrgentStage.cancelled);
      expect(UrgentRequest.fromJson({'status': 'cancelled'}).stage, UrgentStage.cancelled);
      expect(UrgentRequest.fromJson({'status': 'open_pool'}).stage, UrgentStage.active);
      expect(UrgentRequest.fromJson({'can_view': false}).canView, isFalse);
    });

    test('own express/YTX call: the client rejoins as the caller; an ended call is not joinable', () {
      Map<String, dynamic> express({String callStatus = 'calling', String mode = 'direct_on_duty_call'}) => {
        'id': 'r-x',
        'status': 'meeting_active',
        'payload': {
          'secure_chat_room_id': 'room-1',
          'call_id': 'call-1',
          'call_status': callStatus,
          'call_channel': 'audio',
          'assignment_mode': mode,
          'immediate_call': true,
        },
      };

      final live = UrgentRequest.fromJson(express());
      expect(live.callId, 'call-1');
      expect(live.joinsAsCaller, isTrue);
      expect(live.canJoinMeeting, isTrue);

      final ended = UrgentRequest.fromJson(express(callStatus: 'ended'));
      expect(ended.isFinal, isFalse);
      expect(ended.canJoinMeeting, isFalse);

      // Navbatdagi (operator) uchrashuv — chaqiruvchi operator.
      final pool = UrgentRequest.fromJson({
        'id': 'r-p',
        'status': 'meeting_active',
        'payload': {'secure_chat_room_id': 'room-2', 'meeting_call_id': 'meet-2', 'assignment_mode': 'callcenter_pool'},
      });
      expect(pool.canJoinMeeting, isTrue);
      expect(pool.joinsAsCaller, isFalse);
      expect(UrgentRequest.fromJson(express(mode: 'callcenter_pool')).joinsAsCaller, isFalse);
    });

    test('payload lists: history, files, voice notes, result files, eligible sources', () {
      final r = UrgentRequest.fromJson(_expressRecord());
      final h = r.statusHistory.single;
      expect(h.to, 'meeting_active');
      expect(h.byUserId, 'u-client');
      expect(h.at, DateTime.utc(2026, 9, 28, 9));

      expect(r.files.length, 2);
      expect(r.files.first.name, 'a.pdf');
      expect(r.files.first.url, '/uploads/a.pdf');
      expect(r.files[1].name, 'b.png');
      expect(r.files[1].url, '/files/b.png');
      expect(r.files[1].size, 2048);
      expect(r.files[1].contentType, 'image/png');
      expect(r.voiceMessages.single.durationSeconds, 12);
      expect(r.voiceMessages.single.name, 'v.ogg');
      expect(r.resultFiles.single.name, 'Xulosa');
      expect(r.resultFiles.single.url, '/files/result.docx');

      final src = r.eligibleSources.single;
      expect(src.title, 'Konsultatsiya');
      expect(src.serviceKind, 'doc');
    });

    test('withDetailsFrom fills a missing lifecycle and rating only', () {
      final row = UrgentRequest.fromJson({'id': 'a', 'status': 'completed'});
      final full = UrgentRequest.fromJson({
        'id': 'a',
        'status': 'claimed',
        'lifecycle': {
          'next_statuses': ['cancelled'],
          'final_statuses': ['completed'],
        },
        'rating': {'available': true, 'submitted': false, 'deadline_at': '2026-09-28T09:06:14.742794+00:00'},
      });
      final merged = row.withDetailsFrom(full);
      expect(merged.status, 'completed');
      expect(merged.nextStatuses, ['cancelled']);
      expect(merged.rating.isOpen, isTrue);
      expect(row.withDetailsFrom(UrgentRequest.fromJson({'id': 'b'})), same(row));
    });
  });

  group('UrgentRating.fromJson', () {
    test('nested object with a review value', () {
      final r = UrgentRating.fromJson({
        'deadline_at': '2026-09-28T09:06:14.742794+00:00',
        'available': true,
        'submitted': true,
        'value': {'rating': 4, 'comment': 'yaxshi'},
        'remaining_seconds': 120,
        'closed_reason': 'submitted',
      }, const {});
      expect(r.deadlineAt, DateTime.utc(2026, 9, 28, 9, 6, 14, 742, 794));
      expect(r.available, isTrue);
      expect(r.submitted, isTrue);
      expect(r.isOpen, isFalse);
      expect(r.value, 4);
      expect(r.remainingSeconds, 120);
      expect(r.closedReason, 'submitted');
    });

    test('flat keys (document request style)', () {
      final r = UrgentRating.fromJson(null, {
        'rating_deadline_at': '2026-09-28T09:06:14Z',
        'rating_available': true,
        'rating_submitted': false,
        'rating_remaining_seconds': 600,
        'rating_closed_reason': '',
        'rating': 5,
      });
      expect(r.isOpen, isTrue);
      expect(r.value, 5);
      expect(r.remainingSeconds, 600);
      expect(r.hasData, isTrue);
      expect(const UrgentRating.none().hasData, isFalse);
    });
  });

  group('small models', () {
    test('UrgentPerson needs an id; cleanName strips a hex tail only', () {
      expect(UrgentPerson.fromJson({'name': 'x'}), isNull);
      expect(UrgentPerson.fromJson('not a map'), isNull);
      expect(UrgentPerson.cleanName('Ali Valiyev 3f2a9c1d'), 'Ali Valiyev');
      expect(UrgentPerson.cleanName('Ali Valiyev'), 'Ali Valiyev');
      expect(UrgentPerson.cleanName('Ali 123456'), 'Ali 123456');
    });

    test('PhoneGate: reason without flag hides; explicit true shows', () {
      expect(
        PhoneGate.of([
          {'phone_hidden_reason': 'not_yet'},
        ]).visible,
        isFalse,
      );
      final shown = PhoneGate.of([
        {'phone_visible': true},
      ]);
      expect(shown.visible, isTrue);
      expect(shown.phoneFrom([null, '', '+998901112233']), '+998901112233');
      expect(PhoneGate.of(const []).visible, isNull);
      expect(
        PhoneGate.of(const [], [
          {'client_phone_visible': false, 'client_phone_hidden_reason': 'external_advocate'},
        ]).reason,
        'external_advocate',
      );
    });

    test('UrgentAttachment: string, object fallbacks and empties', () {
      expect(UrgentAttachment.fromJson(''), isNull);
      expect(UrgentAttachment.fromJson({'size': 1}), isNull);
      final a = UrgentAttachment.fromJson({
        'id': 'f1',
        'url': 'https://lexgo.api.cognilabs.org/files/x.pdf',
        'name': 'Ariza.pdf',
        'size': 10,
        'content_type': 'application/pdf',
        'uploaded_at': '2026-09-26T12:00:00Z',
        'duration_seconds': 0,
      })!;
      expect(a.id, 'f1');
      expect(a.name, 'Ariza.pdf');
      expect(a.contentType, 'application/pdf');
      expect(a.uploadedAt, DateTime.utc(2026, 9, 26, 12));
      final named = UrgentAttachment.fromJson({'filename': 'only-name.txt'})!;
      expect(named.url, '');
      expect(named.name, 'only-name.txt');
    });

    test('UrgentStatusChange, UrgentLifecycle and UrgentEligibleSource', () {
      final h = UrgentStatusChange.fromJson({
        'from': 'open_pool',
        'to': 'claimed',
        'changed_by_user_id': 'op',
        'changed_at': '2026-09-28T09:01:00Z',
      });
      expect(h.from, 'open_pool');
      expect(h.to, 'claimed');
      expect(UrgentLifecycle.fromJson(null).isEmpty, isTrue);
      final e = UrgentEligibleSource.fromJson({'type': 'document', 'id': 'd1', 'document_type': 'ariza'});
      expect(e.title, 'ariza');
      expect(e.serviceKind, 'ariza');
    });
  });
}
