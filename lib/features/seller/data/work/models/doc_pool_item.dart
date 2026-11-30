import 'package:tezkor_himoya_app/core/network/json_read.dart';

import 'package:tezkor_himoya_app/features/seller/data/work/doc_title.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/models/phone_gate.dart';

/// Navbatchi advokatlar umumiy navbatidagi hujjat so'rovi
/// (`GET /call-center/document-requests/open`).
///
/// Web: `normPoolItem` (`law/lib/services/backend.ts`).
class DocPoolItem {
  const DocPoolItem({
    required this.id,
    required this.status,
    required this.title,
    required this.requestedDocumentType,
    required this.requestedDocumentTypeIsCustom,
    required this.flow,
    required this.clientName,
    required this.clientPhone,
    required this.clientPhoneGate,
    required this.serviceName,
    required this.need,
    required this.createdAt,
    required this.claimUrl,
    required this.canClaim,
  });

  final String id;
  final String status;

  /// Hujjat nomi (xizmat nomiga qaytmaydi).
  final String title;
  final String requestedDocumentType;
  final bool requestedDocumentTypeIsCustom;

  /// `template_lawyer_assisted`, `custom_from_scratch`, `review_existing_document`.
  final String flow;
  final String clientName;
  final String clientPhone;
  final PhoneGate clientPhoneGate;
  final String serviceName;
  final String need;
  final DateTime? createdAt;

  /// Olish yo'li (standart `/call-center/document-requests/{id}/claim`).
  final String claimUrl;

  /// Server ruxsati (bayroq bo'lmasa — `open_pool` holati).
  final bool canClaim;

  factory DocPoolItem.fromJson(Map<String, dynamic> d) {
    final client = dict(d['client']);
    final service = dict(d['service']);
    final template = dict(d['template']);
    final gate = PhoneGate.of([client, d], [d]);
    final id = str(d['id']);
    final status = str(d['status']);
    final ownTitle = str(d['title']);
    final tplTitle = str(template['title']);
    final serviceTitle = str(service['title']);
    final claim = str(d['claim_url']);
    return DocPoolItem(
      id: id,
      status: status,
      title: cleanDocTitle(ownTitle.isNotEmpty ? ownTitle : (tplTitle.isNotEmpty ? tplTitle : str(template['name']))),
      requestedDocumentType: str(d['requested_document_type']),
      requestedDocumentTypeIsCustom: boolOf(d['requested_document_type_is_custom']),
      flow: str(d['flow']),
      clientName: str(client['name']),
      clientPhone: gate.phoneOf([client['phone'], d['client_phone']]),
      clientPhoneGate: gate,
      serviceName: cleanDocTitle(serviceTitle.isNotEmpty ? serviceTitle : str(service['name'])),
      need: str(d['need']),
      createdAt: dateOf(d['created_at']),
      claimUrl: claim.isNotEmpty ? claim : '/call-center/document-requests/${Uri.encodeComponent(id)}/claim',
      canClaim: d['can_claim'] is bool ? d['can_claim'] as bool : status == 'open_pool',
    );
  }
}
