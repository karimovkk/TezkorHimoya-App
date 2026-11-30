import 'package:flutter_test/flutter_test.dart';
import 'package:tezkor_himoya_app/features/documents/data/models/doc_chat_info.dart';
import 'package:tezkor_himoya_app/features/documents/data/models/doc_flow_file.dart';
import 'package:tezkor_himoya_app/features/documents/data/models/doc_flow_item.dart';
import 'package:tezkor_himoya_app/features/documents/data/models/doc_flow_lawyer.dart';
import 'package:tezkor_himoya_app/features/documents/data/models/doc_flow_meeting.dart';

void main() {
  test('DocFlowItem reads a service-flow row', () {
    final it = DocFlowItem.fromJson({
      'id': 'dr-1',
      'mode': 'self',
      'title': 'Даъво аризаси.',
      'requested_document_type': 'Ariza',
      'status': 'claimed',
      'status_label': 'Advokat ish boshladi',
      'next_action': "Advokat hujjatni tayyorlagandan keyin shu sahifada yuklab olasiz",
      'assigned_lawyer': {'id': 'u-7', 'name': 'Aliyev Vali', 'phone': '+998901234567', 'role': 'advokat'},
      'active_meeting': {'status': 'active', 'room_id': 'room-9', 'call_id': 'c-1'},
      'lawyer_request': {'secure_chat_room_id': 'room-5', 'status': 'claimed'},
      'file': {'ready': false, 'format': 'docx'},
      'actions': {'file_download_url': '/document-requests/dr-1/file'},
      'document_request': {'template_id': 'tpl-1', 'work_id': 'LGD-9'},
      'lawyer_request_active': true,
      'created_at': '2026-11-10T08:00:00Z',
      'updated_at': '2026-11-11T08:00:00Z',
    });
    expect(it.id, 'dr-1');
    expect(it.mode, 'manual');
    expect(it.title, 'Даъво аризаси');
    expect(it.statusLabel, 'Advokat ish boshladi');
    expect(it.assignedLawyer?.name, 'Aliyev Vali');
    expect(it.meeting?.active, isTrue);
    expect(it.meeting?.roomId, 'room-9');
    expect(it.meeting?.callId, 'c-1');
    expect(it.secureChatRoomId, 'room-5');
    expect(it.workId, 'LGD-9');
    expect(it.templateId, 'tpl-1');
    expect(it.file.ready, isFalse);
    expect(it.file.downloadUrl, '/document-requests/dr-1/file');
    expect(it.file.format, 'docx');
    expect(it.lawyerRequestActive, isTrue);
    expect(it.held, isFalse);
    expect(it.createdAt, DateTime.utc(2026, 11, 10, 8));
  });

  test('DocFlowItem room fallbacks and service template id', () {
    final it = DocFlowItem.fromJson({
      'id': 'dr-2',
      'mode': 'lawyer',
      'secure_chat_room': {'id': 'room-1'},
      'service': {'document_template_id': 'tpl-9'},
    });
    expect(it.secureChatRoomId, 'room-1');
    expect(it.templateId, 'tpl-9');
    expect(it.meeting, isNull);
    expect(it.assignedLawyer, isNull);
    final meetOnly = DocFlowItem.fromJson({
      'id': 'dr-3',
      'meeting': {'room_id': 'room-m'},
    });
    expect(meetOnly.secureChatRoomId, 'room-m');
  });

  test('DocFlowItem.held: an open gate or a waiting status hides the row', () {
    expect(
      DocFlowItem.fromJson({
        'id': 'a',
        'payment_gate': {'status': 'pending'},
      }).held,
      isTrue,
    );
    expect(
      DocFlowItem.fromJson({
        'id': 'b',
        'lawyer_request': {'status': 'pending_payment'},
      }).held,
      isTrue,
    );
    expect(DocFlowItem.fromJson({'id': 'c', 'status': 'payment_required'}).held, isTrue);
    expect(DocFlowItem.fromJson({'id': 'd', 'status': 'open_pool'}).held, isFalse);
  });

  test('DocFlowFile, DocFlowMeeting and DocFlowLawyer edge cases', () {
    expect(DocFlowFile.fromJson({'ready': 'true', 'download_url': '/f'}, {}).ready, isTrue);
    expect(DocFlowMeeting.tryParse(null), isNull);
    final label = DocFlowMeeting.tryParse('Uchrashuv davom etmoqda')!;
    expect(label.active, isTrue);
    expect(label.status, 'Uchrashuv davom etmoqda');
    expect(DocFlowMeeting.tryParse({'status_label': 'Rejalashtirilgan', 'status': 'scheduled'})!.active, isFalse);
    expect(DocFlowLawyer.tryParse({'role': 'advokat'}), isNull);
    expect(DocFlowLawyer.tryParse({'id': 'u-1'})!.id, 'u-1');
  });

  test('DocChatInfo: room id fallbacks', () {
    final a = DocChatInfo.fromJson({
      'available': true,
      'room': {'room_id': 'r-1'},
      'messages_url': '/m',
    });
    expect(a.roomId, 'r-1');
    expect(a.canOpen, isTrue);
    final b = DocChatInfo.fromJson({'available': false, 'room_id': 'r-2'});
    expect(b.roomId, 'r-2');
    expect(b.canOpen, isFalse);
  });
}
