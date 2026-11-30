import 'package:tezkor_himoya_app/core/network/json_read.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/achievement_group.dart';

/// `GET /marketplace/me/achievements` — versiya ildizlari bo'yicha sahifa
/// (`total` — ildizlar, `total_records` — barcha versiyalar).
class AchievementPage {
  const AchievementPage({required this.groups, required this.total, required this.totalRecords, required this.hasMore});

  final List<AchievementGroup> groups;
  final int total;
  final int totalRecords;
  final bool hasMore;

  factory AchievementPage.fromJson(Map<String, dynamic> j) {
    final groups = listOf(j['groups'])
        .whereType<Map>()
        .map((m) => AchievementGroup.fromJson(dict(m)))
        .whereType<AchievementGroup>()
        .toList();
    return AchievementPage(
      groups: groups,
      total: j['total'] == null ? groups.length : intOf(j['total'], groups.length),
      totalRecords: intOf(j['total_records']),
      hasMore: j['has_more'] == true,
    );
  }
}
