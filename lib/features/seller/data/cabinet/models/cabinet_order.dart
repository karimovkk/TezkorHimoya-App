import 'package:tezkor_himoya_app/core/network/json_read.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/cabinet_json.dart';

/// Kabinetdagi yangi buyurtma (`new_orders[]`, web `dash.ts` `normOrder`).
class CabinetOrder {
  const CabinetOrder({
    required this.id,
    required this.title,
    required this.serviceName,
    required this.status,
    required this.region,
    required this.createdAt,
    required this.deadlineAt,
    required this.source,
    this.workId = '',
    this.contactUnlocked = false,
    this.area = '',
    this.responseMinutes,
  });

  final String id;

  /// Mijoz savoli yoki buyurtma nomi.
  final String title;
  final String serviceName;
  final String status;
  final String region;
  final DateTime? createdAt;

  /// Javob berish muddati.
  final DateTime? deadlineAt;

  /// `marketplace` yoki ''.
  final String source;

  /// `MP-…` / ish raqami ('' — yo'q).
  final String workId;

  /// Mijoz bilan aloqa ochilgan (`contact_unlocked`).
  final bool contactUnlocked;

  /// Yo'nalish kaliti (`area`, `service.category` yoki `details.area`).
  final String area;

  /// Javob oynasi, daqiqada: halqa va orol shu oynadan sanaladi (30 daqiqa
  /// qattiq emas). 2026-11-21 (MOBILE §8): har `new_orders[]` qatorida
  /// tepada `seller_response_minutes` (int, standart 30) — avval u, keyin
  /// eski `details.seller_response_minutes` (web `assignmentOf`). null —
  /// server bermagan.
  final int? responseMinutes;

  factory CabinetOrder.fromJson(Map<String, dynamic> j) {
    final details = dict(j['details']);
    final service = dict(j['service']);
    final question = cleanDocText(str(details['question']));
    return CabinetOrder(
      id: str(j['id']),
      title: question.isNotEmpty
          ? question
          : cleanDocTitle(str(firstNonNull([j['title'], details['title'], service['name']]))),
      serviceName: cleanDocTitle(
        str(
          firstNonNull([
            service['name'],
            service['title'],
            j['service_name'],
            j['service_title'],
            details['service_title'],
            details['service_name'],
          ]),
        ),
      ),
      status: str(j['status']),
      region: str(firstNonNull([j['region'], details['region']])),
      createdAt: dateOf(firstNonNull([j['created_at'], j['createdAt']])),
      deadlineAt: dateOf(
        firstNonNull([
          j['acceptance_deadline_at'],
          details['acceptance_deadline_at'],
          j['confirmation_deadline_at'],
          details['confirmation_deadline_at'],
        ]),
      ),
      source: str(firstNonNull([j['source'], details['marketplace'] == true ? 'marketplace' : null])),
      workId: str(j['work_id']).trim(),
      contactUnlocked: boolOf(j['contact_unlocked']),
      area: str(firstNonNull([j['area'], service['category'], details['area']])).trim(),
      responseMinutes: _minutes(j['seller_response_minutes']) ?? _minutes(details['seller_response_minutes']),
    );
  }

  /// Musbat butun daqiqa (1..1440, `ResponseDeadlines` chegarasi), aks holda null.
  static int? _minutes(Object? raw) {
    final m = intOrNull(raw);
    return m == null || m <= 0 || m > 1440 ? null : m;
  }

  /// Mijoz tomonida hali rasmiylashtirilmagan marketplace buyurtmasi — sotuvchiga ko'rsatilmaydi.
  bool get notReady => source == 'marketplace' && status.toLowerCase() == 'pending_payment';
}
