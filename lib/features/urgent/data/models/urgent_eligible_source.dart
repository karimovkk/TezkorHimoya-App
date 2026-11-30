import 'package:tezkor_himoya_app/core/network/json_read.dart';

/// Ikkinchi fikrni ochgan avvalgi xizmat
/// (`payload.second_opinion_eligible_sources[]`). Xodimlar uchun ma'lumot,
/// mijozga ko'rsatish shart emas.
class UrgentEligibleSource {
  const UrgentEligibleSource({
    required this.type,
    required this.id,
    required this.status,
    required this.title,
    required this.serviceKind,
    required this.createdAt,
  });

  final String type;
  final String id;
  final String status;
  final String title;
  final String serviceKind;
  final DateTime? createdAt;

  factory UrgentEligibleSource.fromJson(Map<String, dynamic> j) => UrgentEligibleSource(
        type: str(j['type']).trim(),
        id: str(j['id']).trim(),
        status: str(j['status']).trim(),
        title: str(pick(j, const ['title', 'service_title', 'document_type'])).trim(),
        serviceKind: str(pick(j, const ['service_kind', 'document_type'])).trim(),
        createdAt: dateOf(j['created_at']),
      );
}
