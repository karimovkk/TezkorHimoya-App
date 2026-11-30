import 'package:tezkor_himoya_app/core/network/json_read.dart';

import 'package:tezkor_himoya_app/features/lawyers/data/models/market_json.dart';
import 'package:tezkor_himoya_app/features/lawyers/data/models/public_achievement.dart';

/// Yutuqlar sahifasi: `{items[], total, count, limit, offset, has_more}`.
///
/// Web: `achievements.ts` → `pageOf`.
class AchievementsPage {
  const AchievementsPage({required this.items, required this.total, required this.hasMore});

  final List<PublicAchievement> items;
  final num total;
  final bool hasMore;

  factory AchievementsPage.fromJson(Object? body) {
    final j = dict(body);
    final items = [
      for (final x in listOf(j['items']))
        if (x is Map) ?PublicAchievement.fromJsonOrNull(dict(x)),
    ];
    return AchievementsPage(
      items: items,
      total: jsNumber(j['total']) ?? items.length,
      hasMore: j['has_more'] == true,
    );
  }
}
