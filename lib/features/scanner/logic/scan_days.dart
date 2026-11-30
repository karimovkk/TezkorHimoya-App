import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/utils/date_format.dart';
import 'package:tezkor_himoya_app/core/scanner/saved_scan.dart';

/// Skanerlarni mahalliy kun bo'yicha guruhlaydi (tartib saqlanadi — eng yangisi birinchi).
List<({DateTime day, List<SavedScan> items})> groupScansByDay(List<SavedScan> items) {
  final groups = <({DateTime day, List<SavedScan> items})>[];
  for (final s in items) {
    final d = s.createdAt.toLocal();
    final day = DateTime(d.year, d.month, d.day);
    if (groups.isNotEmpty && groups.last.day == day) {
      groups.last.items.add(s);
    } else {
      groups.add((day: day, items: [s]));
    }
  }
  return groups;
}

/// "Bugun", "Kecha", "12 noyabr" (boshqa yil — yil bilan). Oy nomi ilova
/// yozuvida (kirill, yangi lotin).
String scanDayLabel(AppLocalizations l, DateTime day, String lang, DateTime now) {
  final today = DateTime.utc(now.year, now.month, now.day);
  final diff = today.difference(DateTime.utc(day.year, day.month, day.day)).inDays;
  if (diff == 0) return l.scannerToday;
  if (diff == 1) return l.scannerYesterday;
  return formatDatePattern(day, day.year == now.year ? 'd MMMM' : 'd MMMM y', dateLocale(lang, l.localeName));
}
