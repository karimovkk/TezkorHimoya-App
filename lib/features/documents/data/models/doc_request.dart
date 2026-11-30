import 'package:tezkor_himoya_app/core/network/json_read.dart';

import 'package:tezkor_himoya_app/features/documents/data/doc_text.dart';
import 'package:tezkor_himoya_app/features/documents/data/models/doc_contract_file.dart';
import 'package:tezkor_himoya_app/features/documents/data/models/doc_rating.dart';

/// Hujjat so'rovi: `GET /document-requests/{id}` (ilova faqat o'qiydi).
///
/// Web: `normDocRequest` (`law/lib/services/backend.ts`).
class DocRequest {
  const DocRequest({
    required this.id,
    required this.requestedDocumentType,
    required this.workId,
    required this.rating,
    required this.templateId,
    required this.title,
    required this.status,
    required this.createdAt,
    required this.assignedLawyerName,
    required this.lawyerRequestActive,
    required this.contractFile,
    this.held = false,
    this.cleared = false,
  });

  final String id;
  final String requestedDocumentType;

  /// `LGD-20260928-F9D03095` — mijoz va advokat shu raqamni ishlatadi.
  final String workId;
  final DocRating rating;
  final String templateId;
  final String title;

  /// `ready_to_generate`, `file_ready`, `open_pool`, `claimed`, `closed`, ...
  final String status;
  final DateTime? createdAt;
  final String? assignedLawyerName;
  final bool lawyerRequestActive;
  final DocContractFile? contractFile;

  /// So'rov hali rasmiylashtirilmagan (sayt tomonida kutilayotgan qadam bor):
  /// ilovada ko'rsatilmaydi.
  final bool held;

  /// Rasmiylashtirish yakunlangan yoki kerak emas: hujjat tayyorlanmoqda.
  final bool cleared;

  factory DocRequest.fromJson(Map<String, dynamic> j) {
    final lr = dict(j['lawyer_request']);
    final al = dict(j['assigned_lawyer'] ?? lr['assigned_lawyer']);
    // Backend bayroqlari (faqat ko'rinishni hal qilish uchun o'qiladi).
    final gate = dict(j['payment_gate']);
    return DocRequest(
      id: str(j['id']),
      requestedDocumentType: str(j['requested_document_type']),
      workId: str(j['work_id'] ?? lr['work_id']),
      rating: DocRating.fromJson(j['rating'], j),
      templateId: str(j['template_id'] ?? j['templateId']),
      title: cleanDocTitle(str(j['title'])),
      status: str(j['status']),
      createdAt: dateOf(j['created_at']),
      assignedLawyerName: strOrNull(al['name'] ?? al['full_name'] ?? j['assigned_lawyer_name']),
      lawyerRequestActive: boolOf(j['lawyer_request_active']),
      contractFile: DocContractFile.tryParse(j['contract_file']),
      held: j['payment_required'] == true || str(gate['status']) == 'pending',
      cleared:
          j['paid'] == true ||
          str(j['payment_status']) == 'paid' ||
          j['requires_payment'] == false ||
          j['auto_confirm_payment'] == true,
    );
  }
}
