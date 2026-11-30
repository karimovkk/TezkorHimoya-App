import 'package:tezkor_himoya_app/core/network/json_read.dart';

import 'package:tezkor_himoya_app/features/lawyers/data/models/backend_label.dart';
import 'package:tezkor_himoya_app/features/lawyers/data/models/market_json.dart';

/// Advokatning profildagi tasdiqlangan yutug'i
/// (`GET /marketplace/lawyers/{id}/achievements`).
///
/// Faqat operator tasdiqlagan ommaviy matn keladi; shaxsiy tavsif, dalillar
/// va AI tahlili hech qachon ko'rsatilmaydi. Bosqich/natija nomi faqat
/// yozuvning o'z `*_label_i18n` idan (kodi ko'rsatilmaydi).
///
/// Web: `law/lib/services/achievements.ts` → `publicAchievementOf`.
class PublicAchievement {
  const PublicAchievement({
    required this.id,
    required this.stage,
    required this.result,
    required this.stageLabel,
    required this.resultLabel,
    required this.categoryTitle,
    required this.year,
    required this.publicDescription,
    required this.verified,
    required this.verifiedAt,
  });

  final String id;
  final String stage;
  final String result;
  final BackendLabel? stageLabel;
  final BackendLabel? resultLabel;
  final String categoryTitle;
  final num? year;
  final String publicDescription;

  /// `lexgo_verified == true`.
  final bool verified;
  final DateTime? verifiedAt;

  /// `id` bo'lmasa null.
  static PublicAchievement? fromJsonOrNull(Map<String, dynamic> j) {
    final id = str(j['id']);
    if (id.isEmpty) return null;
    return PublicAchievement(
      id: id,
      stage: str(j['process_stage']),
      result: str(j['result_scope']),
      stageLabel: BackendLabel.ofField(j, 'process_stage'),
      resultLabel: BackendLabel.ofField(j, 'result_scope'),
      categoryTitle: str(j['category_title']),
      year: jsNumber(j['year']),
      publicDescription: str(j['public_description']),
      verified: j['lexgo_verified'] == true,
      verifiedAt: dateOf(j['verified_at']),
    );
  }
}
