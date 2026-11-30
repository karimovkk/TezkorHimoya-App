import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/achievement.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/achievement_group.dart';

/// Yutuqlar ro'yxatining filtri (kapsulalar): hammasi, tasdiqlangan,
/// tekshiruvda (dastur va operator), qaytarilgan (tuzatish so'ralgan va rad
/// etilgan). Kirishda doim [all] (2026-11-24 qoidasi: avtomatik filtr yo'q).
enum AchievementFilter { all, approved, pending, returned }

/// Kartadagi yozuv [filter] ga mosmi.
bool achievementMatches(AchievementGroup g, AchievementFilter filter) {
  final s = g.shown?.status ?? '';
  return switch (filter) {
    AchievementFilter.all => true,
    AchievementFilter.approved => s == 'approved',
    AchievementFilter.pending => s == 'ai_analysis_pending' || s == 'pending_review',
    AchievementFilter.returned => s == 'changes_requested' || s == 'rejected',
  };
}

/// Ro'yxatda yozuvi bor holat filtrlari, tartibda ([AchievementFilter.all] siz):
/// bo'sh kapsula chizilmaydi; bittasi qolsa — filtr umuman kerak emas.
List<AchievementFilter> achievementFiltersPresent(List<AchievementGroup> groups) => [
  for (final f in const [AchievementFilter.approved, AchievementFilter.pending, AchievementFilter.returned])
    if (groups.any((g) => achievementMatches(g, f))) f,
];

/// Yangi versiya mumkinmi (web: `status != superseded && !pending`): tekshiruvdagi
/// versiya bo'lsa yoki yozuv almashtirilgan bo'lsa — yo'q.
bool achievementCanRevise(AchievementGroup g) {
  final shown = g.shown;
  return shown != null && shown.status != 'superseded' && g.pending == null;
}

/// Yangi versiya qaysi yozuvdan boshlanadi (`source_id`): eng oxirgisi.
Achievement? achievementReviseSource(AchievementGroup g) => g.latest ?? g.shown;
