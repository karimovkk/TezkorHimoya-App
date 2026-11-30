import 'package:tezkor_himoya_app/core/network/json_read.dart';

import 'package:tezkor_himoya_app/features/documents/data/doc_text.dart';
import 'package:tezkor_himoya_app/features/documents/data/models/doc_flow_file.dart';
import 'package:tezkor_himoya_app/features/documents/data/models/doc_flow_lawyer.dart';
import 'package:tezkor_himoya_app/features/documents/data/models/doc_flow_meeting.dart';
import 'package:tezkor_himoya_app/features/documents/data/models/doc_rating.dart';

/// "Yuridik hujjatlarim" qatori: `GET /document-requests/service-flow`.
/// `id` — hujjat so'rovining o'zi (`/document-requests/{id}`).
///
/// Web: `normClientDocFlowItem` (`law/lib/services/backend.ts`).
class DocFlowItem {
  const DocFlowItem({
    required this.id,
    required this.mode,
    required this.title,
    required this.requestedDocumentType,
    required this.requestedDocumentTypeIsCustom,
    required this.status,
    required this.statusLabel,
    required this.nextAction,
    required this.assignedLawyer,
    required this.meeting,
    required this.secureChatRoomId,
    required this.workId,
    required this.rating,
    required this.file,
    required this.lawyerRequestActive,
    required this.templateId,
    required this.createdAt,
    required this.updatedAt,
    this.held = false,
  });

  final String id;

  /// `manual` (eski nomi `self`), `ai`, `lawyer`.
  final String mode;
  final String title;
  final String requestedDocumentType;
  final bool requestedDocumentTypeIsCustom;
  final String status;

  /// Server yorlig'i (faqat o'zbekcha).
  final String statusLabel;
  final String nextAction;
  final DocFlowLawyer? assignedLawyer;
  final DocFlowMeeting? meeting;

  /// Advokat ishni olganda ochilgan xavfsiz chat xonasi.
  final String secureChatRoomId;
  final String workId;
  final DocRating rating;
  final DocFlowFile file;
  final bool lawyerRequestActive;
  final String templateId;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  /// Qator hali rasmiylashtirilmagan (sayt tomonida kutilayotgan qadam bor):
  /// ilovada ko'rsatilmaydi.
  final bool held;

  factory DocFlowItem.fromJson(Map<String, dynamic> d) {
    final file = dict(d['file']);
    final actions = dict(d['actions']);
    final meetRaw = d['meeting'] ?? d['active_meeting'] ?? d['meeting_status'];
    final meetD = meetRaw is Map ? dict(meetRaw) : const <String, dynamic>{};
    final mode = str(d['mode']);
    return DocFlowItem(
      id: str(d['id']),
      mode: mode == 'self' ? 'manual' : mode,
      title: cleanDocTitle(str(d['title'])),
      requestedDocumentType: str(d['requested_document_type']),
      requestedDocumentTypeIsCustom: boolOf(d['requested_document_type_is_custom']),
      status: str(d['status']),
      statusLabel: str(d['status_label']),
      nextAction: str(d['next_action']),
      assignedLawyer: DocFlowLawyer.tryParse(d['assigned_lawyer']),
      meeting: DocFlowMeeting.tryParse(meetRaw),
      secureChatRoomId:
          strOrNull(d['secure_chat_room_id']) ??
          strOrNull(dict(d['secure_chat_room'])['id']) ??
          strOrNull(dict(d['lawyer_request'])['secure_chat_room_id']) ??
          strOrNull(d['chat_room_id']) ??
          strOrNull(d['room_id']) ??
          str(meetD['room_id']),
      workId: str(d['work_id'] ?? dict(d['document_request'])['work_id']),
      rating: DocRating.fromJson(d['rating'], d),
      file: DocFlowFile.fromJson(file, actions),
      lawyerRequestActive: boolOf(d['lawyer_request_active']),
      templateId: str(
        dict(d['document_request'])['template_id'] ?? d['template_id'] ?? dict(d['service'])['document_template_id'],
      ),
      createdAt: dateOf(d['created_at']),
      updatedAt: dateOf(d['updated_at']),
      held: _heldOf(d),
    );
  }

  /// Backend bayroqlari bo'yicha (faqat ko'rinishni hal qilish uchun o'qiladi).
  static bool _heldOf(Map<String, dynamic> d) {
    const waiting = {'payment_required', 'pending_payment'};
    return d['payment_required'] == true ||
        dict(d['document_request'])['payment_required'] == true ||
        str(dict(d['payment_gate'])['status']) == 'pending' ||
        waiting.contains(str(d['status'])) ||
        waiting.contains(str(dict(d['lawyer_request'])['status']));
  }
}
