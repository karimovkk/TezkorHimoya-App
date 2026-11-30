import 'package:tezkor_himoya_app/core/network/json_read.dart';

import 'package:tezkor_himoya_app/features/seller/data/work/models/doc_final_file.dart';

/// Hujjatni mijozga yetkazish javobi: muharrirdan yakunlash
/// (`POST {finalize_url}`) yoki eski DOCX yuklash (`POST {fulfill_file_url}`).
///
/// Web: `finalizeDocumentRequest`, `fulfillLawyerDocumentRequestFile`
/// (`law/lib/services/backend.ts`).
class DocDeliveryResult {
  const DocDeliveryResult({required this.documentRequestStatus, required this.lawyerRequestStatus, required this.file});

  /// `request.status` (`file_ready`).
  final String documentRequestStatus;

  /// `lawyer_request.status` (`completed`; DOCX yuklashda bo'lmaydi).
  final String lawyerRequestStatus;
  final DocFinalFile? file;

  /// Mijozga yetkazildimi.
  bool get delivered => lawyerRequestStatus == 'completed' || documentRequestStatus == 'file_ready';

  factory DocDeliveryResult.fromJson(Map<String, dynamic> d) => DocDeliveryResult(
    documentRequestStatus: str(dict(d['request'])['status']),
    lawyerRequestStatus: str(dict(d['lawyer_request'])['status']),
    file: DocFinalFile.tryParse(d['file']),
  );
}
