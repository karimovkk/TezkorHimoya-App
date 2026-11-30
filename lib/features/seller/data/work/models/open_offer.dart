import 'package:tezkor_himoya_app/core/network/json_read.dart';

import 'package:tezkor_himoya_app/features/seller/data/work/doc_title.dart';

/// Yangi buyurtma taklifi: `GET /orders` qatori (yupqa shakl).
///
/// Web: `normOrder` (`law/lib/services/backend.ts`).
class OpenOffer {
  const OpenOffer({
    required this.id,
    required this.workId,
    required this.title,
    required this.serviceName,
    required this.status,
    required this.contactUnlocked,
    required this.areaKey,
    required this.region,
    required this.createdAt,
    required this.lawyerName,
    required this.deadlineAt,
    required this.source,
    required this.regionSource,
  });

  final String id;
  final String workId;

  /// Mijoz savoli (`details.question`) yoki xizmat nomi.
  final String title;
  final String serviceName;

  /// Kichik harflarda emas — server qanday bersa (filtrlashda kichik harf).
  final String status;
  final bool contactUnlocked;
  final String areaKey;
  final String region;
  final DateTime? createdAt;
  final String lawyerName;

  /// Javob muddati (`acceptance_deadline_at` / `confirmation_deadline_at`).
  final DateTime? deadlineAt;

  /// `marketplace` — marketplace buyurtmasi (tafsiloti seller order ekranida).
  final String source;
  final String regionSource;

  bool get isMarketplace => source.toLowerCase() == 'marketplace';

  factory OpenOffer.fromJson(Map<String, dynamic> d) {
    final details = dict(d['details']);
    final service = dict(d['service']);
    final question = cleanDocText(str(details['question']));
    final rawTitle = str(d['title'] ?? details['title'] ?? service['name']);
    return OpenOffer(
      id: str(d['id']),
      workId: str(d['work_id']),
      title: question.isNotEmpty ? question : cleanDocTitle(rawTitle),
      serviceName: cleanDocTitle(
        str(
          service['name'] ??
              service['title'] ??
              d['service_name'] ??
              d['service_title'] ??
              details['service_title'] ??
              details['service_name'],
        ),
      ),
      status: str(d['status']),
      contactUnlocked: boolOf(d['contact_unlocked']),
      areaKey: str(d['area'] ?? service['category'] ?? details['area']),
      region: str(d['region'] ?? details['region']),
      createdAt: dateOf(d['created_at'] ?? d['createdAt']),
      lawyerName: str(d['lawyer_name'] ?? dict(d['lawyer'])['name']),
      deadlineAt: dateOf(
        d['acceptance_deadline_at'] ??
            details['acceptance_deadline_at'] ??
            d['confirmation_deadline_at'] ??
            details['confirmation_deadline_at'],
      ),
      source: str(d['source'] ?? (details['marketplace'] == true ? 'marketplace' : '')),
      regionSource: str(details['region_source']),
    );
  }
}
