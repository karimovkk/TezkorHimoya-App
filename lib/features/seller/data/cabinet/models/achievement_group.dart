import 'package:tezkor_himoya_app/core/network/json_read.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/achievement.dart';

/// Bitta yutuqning versiyalari: amaldagisi, tekshiruvdagisi va eng oxirgisi.
class AchievementGroup {
  const AchievementGroup({
    required this.rootId,
    required this.current,
    required this.pending,
    required this.latest,
    required this.revisionCount,
  });

  final String rootId;

  /// Tasdiqlangan (amaldagi) versiya.
  final Achievement? current;

  /// Tekshiruvdagi yangi versiya.
  final Achievement? pending;
  final Achievement? latest;
  final int revisionCount;

  /// `root_id` yoki biror versiya bo'lmasa null.
  static AchievementGroup? fromJson(Map<String, dynamic> j) {
    final g = AchievementGroup(
      rootId: str(j['root_id']).trim(),
      current: Achievement.fromJson(j['current']),
      pending: Achievement.fromJson(j['pending_revision']),
      latest: Achievement.fromJson(j['latest']),
      revisionCount: j['revision_count'] == null ? 1 : intOf(j['revision_count'], 1),
    );
    if (g.rootId.isEmpty || g.shown == null) return null;
    return g;
  }

  /// Kartada ko'rsatiladigan versiya.
  Achievement? get shown => pending ?? latest ?? current;
}
