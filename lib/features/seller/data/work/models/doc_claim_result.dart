import 'package:tezkor_himoya_app/core/network/json_read.dart';

/// Navbatdan ishni olish javobi (`POST {claim_url}`).
///
/// Web: `claimDocumentRequest` (`law/lib/services/backend.ts`).
class DocClaimResult {
  const DocClaimResult({
    required this.recordId,
    required this.documentRequestStatus,
    required this.lawyerRequestStatus,
    required this.secureChatRoomId,
    required this.nextAction,
  });

  /// Advokat yozuvi id (javobda bo'lmasa olish yo'lidan).
  final String recordId;
  final String documentRequestStatus;
  final String lawyerRequestStatus;
  final String secureChatRoomId;
  final String nextAction;

  factory DocClaimResult.fromJson(Map<String, dynamic> d, {String claimUrl = ''}) {
    final docReq = dict(d['document_request']);
    final lr = dict(d['lawyer_request']);
    final room = dict(d['secure_chat_room']);
    final fromUrl = RegExp(r'document-requests/([^/]+)/claim').firstMatch(claimUrl)?.group(1) ?? '';
    final own = str(lr['id'] ?? d['id']);
    return DocClaimResult(
      recordId: own.isNotEmpty ? own : Uri.decodeComponent(fromUrl),
      documentRequestStatus: str(docReq['status']),
      lawyerRequestStatus: str(lr['status']),
      secureChatRoomId: str(room['id'] ?? room['room_id']),
      nextAction: str(d['next_action']),
    );
  }
}
