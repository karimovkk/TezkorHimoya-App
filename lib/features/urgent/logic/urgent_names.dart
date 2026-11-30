import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/l10n/server_text.dart';

import 'package:tezkor_himoya_app/features/urgent/data/models/urgent_kinds.dart';

/// Tezkor advokat nomlari va jarayon bosqichi — UI'siz (BuildContext va
/// vidjetlarsiz). Ekranlar ularni `UrgentLabels` orqali, Live Activity esa
/// to'g'ridan-to'g'ri ishlatadi.
abstract final class UrgentNames {
  /// `snake_case` → "Snake case" (noma'lum holat/slug uchun).
  static String humanize(String raw) {
    final s = raw.trim().replaceAll(RegExp(r'[_\-]+'), ' ');
    if (s.isEmpty) return '';
    return s[0].toUpperCase() + s.substring(1);
  }

  /// Xizmat turi nomi. Backend nomlari faqat o'zbekcha keladi, shuning uchun
  /// ma'lum kalit — ilova tarjimasi, noma'lumi — backend nomi ([fallback],
  /// ilova yozuvida — `serverTextIn`).
  static String kind(AppLocalizations l, String key, [String fallback = '']) => switch (key) {
    UrgentKinds.video => l.urgentKindVideo,
    UrgentKinds.express => l.urgentKindExpress,
    UrgentKinds.traffic => l.urgentKindTraffic,
    UrgentKinds.chat => l.urgentKindChat,
    UrgentKinds.secondSingle => l.urgentKindSecondSingle,
    UrgentKinds.secondGroup => l.urgentKindSecondGroup,
    UrgentKinds.legacy => l.urgentKindLegacy,
    _ => fallback.isNotEmpty ? serverTextIn(l, fallback) : humanize(key),
  };

  /// Jarayon bosqichi: 1 yuborildi, 2 qabul qilindi, 3 konsultatsiya,
  /// 4 yakunlandi; 0 — bekor qilingan yoki muddati o'tgan.
  static int step(String status) => switch (status) {
        'claimed' || 'scheduled' => 2,
        'in_progress' || 'meeting_active' => 3,
        'completed' => 4,
        'cancelled' || 'expired' => 0,
        _ => 1,
      };
}
