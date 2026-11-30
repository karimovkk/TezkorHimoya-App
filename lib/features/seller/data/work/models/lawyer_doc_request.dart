import 'package:tezkor_himoya_app/core/network/json_read.dart';

import 'package:tezkor_himoya_app/features/seller/data/work/doc_title.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/models/doc_final_file.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/models/doc_template_file.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/models/phone_gate.dart';

/// Advokat ishidagi hujjat so'rovi (`GET /lawyers/me/document-requests[/{id}]`).
///
/// Qator tekis yoki `{lawyer_request, request|document_request}` ko'rinishida
/// keladi. [id] — `lawyer_request` yozuvi id (tafsilot va yuklash yo'llari
/// shunga bog'langan).
///
/// Web: `normLawyerDocRequest` (`law/lib/services/backend.ts`).
class LawyerDocRequest {
  const LawyerDocRequest({
    required this.id,
    required this.flow,
    required this.need,
    required this.status,
    required this.title,
    required this.requestedDocumentType,
    required this.requestedDocumentTypeIsCustom,
    required this.clientName,
    required this.clientPhone,
    required this.clientPhoneGate,
    required this.serviceName,
    required this.answers,
    required this.createdAt,
    required this.templateFile,
    required this.fulfillFileUrl,
    required this.editorUrl,
    required this.meetingUrl,
    required this.canClaim,
    required this.canOpenEditor,
    required this.serviceId,
    required this.templateId,
    required this.templateName,
    required this.assignedLawyerName,
    required this.assignedLawyerUserId,
    required this.secureChatRoomId,
    required this.requestId,
    required this.requestStatus,
    required this.requestWorkId,
    required this.finalFile,
    required this.editorBlockReason,
    required this.systemEditorSupported,
  });

  final String id;
  final String flow;
  final String need;

  /// `open_pool`, `claimed`, `completed` (navbat oqimi) yoki eski holatlar.
  final String status;
  final String title;
  final String requestedDocumentType;
  final bool requestedDocumentTypeIsCustom;
  final String clientName;
  final String clientPhone;
  final PhoneGate clientPhoneGate;
  final String serviceName;

  /// Mijoz javoblari (maydon nomi → qiymat).
  final Map<String, dynamic> answers;
  final DateTime? createdAt;
  final DocTemplateFile? templateFile;

  /// Eski (navbatdan oldingi) yetkazish: DOCX yuklash yo'li.
  final String fulfillFileUrl;

  /// Olingandan keyin to'ladi ('' — hali yo'q).
  final String editorUrl;
  final String meetingUrl;
  final bool canClaim;
  final bool canOpenEditor;
  final String serviceId;
  final String templateId;
  final String templateName;
  final String assignedLawyerName;
  final String assignedLawyerUserId;

  /// Mijoz bilan xavfsiz chat ('' — yo'q).
  final String secureChatRoomId;

  /// Ichki hujjat so'rovi (`request` / `document_request`).
  final String requestId;
  final String requestStatus;
  final String requestWorkId;

  /// Tayyor fayl (`request.contract_file`).
  final DocFinalFile? finalFile;

  /// Muharrir yopiq bo'lsa server sababi ('' — aytilmagan).
  final String editorBlockReason;

  /// Tizim muharriri qo'llab-quvvatlanadimi (null — aytilmagan).
  final bool? systemEditorSupported;

  /// Navbat oqimidagi yozuv (muharrir orqali yetkaziladi).
  bool get poolFlow => const {'open_pool', 'claimed', 'completed'}.contains(status);

  factory LawyerDocRequest.fromJson(Map<String, dynamic> d) {
    final lr = d['lawyer_request'] is Map ? dict(d['lawyer_request']) : d;
    final req = dict(d['request'] ?? d['document_request'] ?? d);
    final client = dict(lr['client'] ?? d['client']);
    final service = dict(lr['service'] ?? d['service']);
    final template = dict(lr['template'] ?? d['template']);
    final lawyer = dict(lr['assigned_lawyer'] ?? d['assigned_lawyer']);
    final room = dict(lr['secure_chat_room'] ?? d['secure_chat_room']);
    final status = str(lr['status'] ?? d['status']);
    final gate = PhoneGate.of([client, lr, d], [lr, d]);
    final id = str(lr['id'] ?? d['id']);
    final fulfill = str(lr['fulfill_file_url'] ?? d['fulfill_file_url']);
    final lawyerName = str(lawyer['name']);
    final reqLr = dict(req['lawyer_request']);
    final se = [
      lr['system_editor_supported'],
      req['system_editor_supported'],
      d['system_editor_supported'],
    ].firstWhere((v) => v is bool, orElse: () => null);
    final blockReason = [
      lr['editor_block_reason'],
      req['editor_block_reason'],
      d['editor_block_reason'],
    ].map(str).firstWhere((s) => s.isNotEmpty, orElse: () => '');
    return LawyerDocRequest(
      id: id,
      flow: str(d['flow'] ?? lr['flow']),
      need: str(lr['need'] ?? d['need']),
      status: status,
      title: cleanDocTitle(str(lr['title'] ?? d['title'])),
      requestedDocumentType: str(lr['requested_document_type'] ?? d['requested_document_type']),
      requestedDocumentTypeIsCustom: boolOf(
        lr['requested_document_type_is_custom'] ?? d['requested_document_type_is_custom'],
      ),
      clientName: str(lr['client_name'] ?? client['name']),
      clientPhone: gate.phoneOf([client['phone'], lr['client_phone'], d['client_phone']]),
      clientPhoneGate: gate,
      serviceName: cleanDocTitle(str(service['title'] ?? service['name'])),
      answers: dict(lr['answers'] ?? d['answers']),
      createdAt: dateOf(lr['created_at'] ?? d['created_at']),
      templateFile: DocTemplateFile.tryParse(lr['template_file'] ?? d['template_file']),
      fulfillFileUrl: fulfill.isNotEmpty
          ? fulfill
          : '/lawyers/me/document-requests/${Uri.encodeComponent(id)}/fulfill-file',
      editorUrl: str(lr['editor_url'] ?? d['editor_url']),
      meetingUrl: str(lr['meeting_url'] ?? d['meeting_url']),
      canClaim: lr['can_claim'] is bool ? lr['can_claim'] as bool : status == 'open_pool',
      canOpenEditor: lr['can_open_editor'] is bool ? lr['can_open_editor'] as bool : status == 'claimed',
      serviceId: str(service['id'] ?? lr['service_id'] ?? d['service_id']),
      templateId: str(template['id'] ?? lr['template_id'] ?? d['template_id']),
      templateName: cleanDocTitle(str(template['title'] ?? template['name'])),
      assignedLawyerName: lawyerName.isNotEmpty
          ? lawyerName
          : [str(lawyer['first_name']), str(lawyer['last_name'])].where((s) => s.isNotEmpty).join(' '),
      assignedLawyerUserId: str(lr['assigned_lawyer_user_id'] ?? d['assigned_lawyer_user_id'] ?? lawyer['id']),
      secureChatRoomId: str(room['id'] ?? room['room_id'] ?? lr['secure_chat_room_id'] ?? d['secure_chat_room_id']),
      requestId: str(req['id']),
      requestStatus: str(req['status']),
      requestWorkId: str(req['work_id'] ?? reqLr['work_id']),
      finalFile: DocFinalFile.tryParse(req['contract_file']),
      editorBlockReason: blockReason,
      systemEditorSupported: se is bool ? se : null,
    );
  }
}
