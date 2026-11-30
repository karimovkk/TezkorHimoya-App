import 'package:tezkor_himoya_app/core/network/json_read.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/experience_item.dart';

/// Bitta tajribaning versiyalari (backend `root_id` bo'yicha guruhlaydi).
class ExperienceGroup {
  const ExperienceGroup({
    required this.rootId,
    required this.current,
    required this.pending,
    required this.latest,
    required this.revisionCount,
  });

  final String rootId;

  /// Amaldagi (tasdiqlangan) versiya.
  final ExperienceItem? current;

  /// Tekshiruvdagi versiya.
  final ExperienceItem? pending;
  final ExperienceItem? latest;
  final int revisionCount;

  /// `root_id` yoki biror versiya bo'lmasa null.
  static ExperienceGroup? fromJson(Map<String, dynamic> j) {
    final g = ExperienceGroup(
      rootId: str(j['root_id']).trim(),
      current: ExperienceItem.fromJson(j['current']),
      pending: ExperienceItem.fromJson(j['pending_revision']),
      latest: ExperienceItem.fromJson(j['latest']),
      revisionCount: j['revision_count'] == null ? 1 : intOf(j['revision_count'], 1),
    );
    if (g.rootId.isEmpty || g.shown == null) return null;
    return g;
  }

  /// `GET /marketplace/me/experience` javobidagi `groups`.
  static List<ExperienceGroup> listOfJson(Object? body) =>
      listOf(dict(body)['groups'])
          .whereType<Map>()
          .map((m) => ExperienceGroup.fromJson(dict(m)))
          .whereType<ExperienceGroup>()
          .toList();

  /// Kartada ko'rsatiladigan versiya.
  ExperienceItem? get shown => current ?? pending ?? latest;

  /// Operator qaytargan (rad etilgan yoki tuzatish so'ralgan) oxirgi versiya.
  ExperienceItem? get turnedBack {
    final l = latest;
    if (pending != null || l == null) return null;
    return l.status == 'rejected' || l.status == 'changes_requested' ? l : null;
  }

  /// Yozuv turi (ko'rsatilgan versiya bo'yicha).
  String get kind => shown?.kind ?? ExperienceItem.categoryKind;
}
