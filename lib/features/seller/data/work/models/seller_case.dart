import 'package:tezkor_himoya_app/core/network/json_read.dart';

/// Advokatning ishi (`GET /lawyers/me/cases`). Alohida GET yo'q — tafsilot
/// ro'yxat qatoridan quriladi.
///
/// Web: `normCase` (`law/lib/services/backend.ts`).
class SellerCase {
  const SellerCase({
    required this.id,
    required this.workId,
    required this.caseNumber,
    required this.caseType,
    required this.stage,
    required this.status,
    required this.nextAction,
    required this.deadlineAt,
    required this.title,
    required this.description,
    required this.clientUserId,
    required this.lawyerUserId,
    required this.orderId,
  });

  final String id;
  final String workId;

  /// `CASE-…` raqami (bo'lmasa `work_id`).
  final String caseNumber;

  /// Ish turi yoki sarlavha.
  final String caseType;

  /// Erkin matn.
  final String stage;

  /// `new`, `active`, `investigation`, `court`, `appeal`, `completed`, `archived`.
  final String status;
  final String nextAction;
  final DateTime? deadlineAt;
  final String title;
  final String description;
  final String clientUserId;
  final String lawyerUserId;

  /// Bog'langan buyurtma ('' — yo'q).
  final String orderId;

  factory SellerCase.fromJson(Map<String, dynamic> d) => SellerCase(
        id: str(d['id']),
        workId: str(d['work_id']),
        caseNumber: str(d['case_number'] ?? d['caseNumber'] ?? d['work_id']),
        caseType: str(d['title'] ?? d['case_type'] ?? d['caseType']),
        stage: str(d['stage']),
        status: str(d['status']),
        nextAction: str(d['next_action'] ?? d['nextAction']),
        deadlineAt: dateOf(d['deadline_at'] ?? d['deadlineAt']),
        title: str(d['title'] ?? d['case_type']),
        description: str(d['description']),
        clientUserId: str(d['client_user_id']),
        lawyerUserId: str(d['lawyer_user_id']),
        orderId: str(d['order_id']),
      );

  /// Saqlashdan keyin mahalliy nusxa (server javobi bo'lmasa).
  SellerCase copyWith({String? status, String? stage, String? nextAction}) => SellerCase(
        id: id,
        workId: workId,
        caseNumber: caseNumber,
        caseType: caseType,
        stage: stage ?? this.stage,
        status: status ?? this.status,
        nextAction: nextAction ?? this.nextAction,
        deadlineAt: deadlineAt,
        title: title,
        description: description,
        clientUserId: clientUserId,
        lawyerUserId: lawyerUserId,
        orderId: orderId,
      );
}
