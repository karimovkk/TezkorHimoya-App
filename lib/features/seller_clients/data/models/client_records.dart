/// Mijoz kartasidagi yozuvlar (`GET /lawyers/me/clients/{id}`): ishlar,
/// buyurtmalar, maxfiy chatlar, hujjatlar va tarix qatorlari.
///
/// Web: `getLawyerClientDetail` → `normCase`, `normOrder`,
/// `normDocRequest` (`law/lib/services/backend.ts`).
/// Faqat kartada ko'rsatiladigan maydonlar o'qiladi.
library;

import 'package:flutter/foundation.dart' show immutable;

import 'package:tezkor_himoya_app/core/network/json_read.dart';

/// Ish (`normCase`).
@immutable
class ClientCase {
  const ClientCase({
    required this.id,
    this.number = '',
    this.title = '',
    this.stage = '',
    this.status = '',
    this.deadlineAt,
    this.orderId = '',
  });

  final String id;

  /// Ish raqami (`CASE-XXXXX`).
  final String number;
  final String title;

  /// Bosqich — advokat yozgan erkin matn.
  final String stage;
  final String status;
  final DateTime? deadlineAt;
  final String orderId;

  factory ClientCase.fromJson(Map<String, dynamic> d) => ClientCase(
    id: str(d['id']).trim(),
    number: str(pick(d, const ['case_number', 'caseNumber', 'work_id'])).trim(),
    title: str(pick(d, const ['title', 'case_type', 'caseType'])).trim(),
    stage: str(d['stage']).trim(),
    status: str(d['status']).trim(),
    deadlineAt: dateOf(pick(d, const ['deadline_at', 'deadlineAt'])),
    orderId: str(d['order_id']).trim(),
  );
}

/// Buyurtma (`normOrder`).
@immutable
class ClientOrder {
  const ClientOrder({
    required this.id,
    this.workId = '',
    this.serviceName = '',
    this.title = '',
    this.question = '',
    this.status = '',
    this.cleared = false,
    this.createdAt,
  });

  final String id;
  final String workId;
  final String serviceName;
  final String title;

  /// Mijozning o'z savoli (xizmat nomi bo'lmasa sarlavha o'rnida).
  final String question;
  final String status;

  /// Buyurtma platformada tasdiqlangan (backend bayrog'i).
  final bool cleared;
  final DateTime? createdAt;

  /// Ko'rsatiladigan nom: xizmat, sarlavha, bo'lmasa savol.
  String get displayTitle => [serviceName, title, question].firstWhere((s) => s.isNotEmpty, orElse: () => '');

  factory ClientOrder.fromJson(Map<String, dynamic> d) {
    final details = dict(d['details']);
    final service = dict(d['service']);
    return ClientOrder(
      id: str(d['id']).trim(),
      workId: str(d['work_id']).trim(),
      serviceName: str(
        pick(service, const ['name', 'title']) ??
            pick(d, const ['service_name', 'service_title']) ??
            pick(details, const ['service_title', 'service_name']),
      ).trim(),
      title: str(pick(d, const ['title']) ?? details['title']).trim(),
      question: str(details['question']).trim(),
      status: str(d['status']).trim(),
      cleared: str(d['payment_status']).trim().toLowerCase() == 'paid',
      createdAt: dateOf(pick(d, const ['created_at', 'createdAt'])),
    );
  }
}

/// Maxfiy chat xonasi.
@immutable
class ClientChat {
  const ClientChat({required this.id, this.status = '', this.orderId = '', this.caseId = '', this.createdAt});

  /// Xona id si (`Routes.sellerChat`).
  final String id;
  final String status;
  final String orderId;
  final String caseId;
  final DateTime? createdAt;

  factory ClientChat.fromJson(Map<String, dynamic> d) => ClientChat(
    id: str(pick(d, const ['id', 'room_id'])).trim(),
    status: str(d['status']).trim(),
    orderId: str(d['order_id']).trim(),
    caseId: str(d['case_id']).trim(),
    createdAt: dateOf(d['created_at']),
  );
}

/// Hujjat so'rovi (`normDocRequest`).
@immutable
class ClientDocument {
  const ClientDocument({required this.id, this.title = '', this.documentType = '', this.status = '', this.createdAt});

  final String id;
  final String title;
  final String documentType;
  final String status;
  final DateTime? createdAt;

  /// Ko'rsatiladigan nom: sarlavha, bo'lmasa hujjat turi.
  String get displayTitle => title.isNotEmpty ? title : documentType;

  factory ClientDocument.fromJson(Map<String, dynamic> d) => ClientDocument(
    id: str(d['id']).trim(),
    title: str(d['title']).trim(),
    documentType: str(pick(d, const ['document_type', 'documentType', 'requested_document_type'])).trim(),
    status: str(d['status']).trim(),
    createdAt: dateOf(d['created_at']),
  );
}

/// Tarix qatori: `order`, `case`, `secure_chat`, `manual_client` (va boshqalar).
@immutable
class ClientEvent {
  const ClientEvent({required this.type, required this.id, this.title = '', this.status = '', this.at});

  final String type;
  final String id;
  final String title;
  final String status;

  /// Yangilangan, bo'lmasa yaratilgan vaqt.
  final DateTime? at;

  factory ClientEvent.fromJson(Map<String, dynamic> d) => ClientEvent(
    type: str(d['type']).trim().toLowerCase(),
    id: str(d['id']).trim(),
    title: str(d['title']).trim(),
    status: str(d['status']).trim(),
    at: dateOf(d['updated_at']) ?? dateOf(d['created_at']),
  );
}
