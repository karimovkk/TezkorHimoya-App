import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/recording/meeting_recording.dart';
import 'package:tezkor_himoya_app/core/utils/date_format.dart';

/// Yozuvlarni mahalliy kun bo'yicha guruhlaydi (tartib saqlanadi — eng yangisi birinchi).
List<({DateTime day, List<MeetingRecording> items})> groupRecordingsByDay(List<MeetingRecording> items) {
  final groups = <({DateTime day, List<MeetingRecording> items})>[];
  for (final r in items) {
    final d = r.createdAt.toLocal();
    final day = DateTime(d.year, d.month, d.day);
    if (groups.isNotEmpty && groups.last.day == day) {
      groups.last.items.add(r);
    } else {
      groups.add((day: day, items: [r]));
    }
  }
  return groups;
}

/// "Bugun", "Kecha", "12 noyabr" (boshqa yil — yil bilan). Oy nomi ilova
/// yozuvida (kirill, yangi lotin).
String recordingDayLabel(AppLocalizations l, DateTime day, String lang, DateTime now) {
  final today = DateTime.utc(now.year, now.month, now.day);
  final diff = today.difference(DateTime.utc(day.year, day.month, day.day)).inDays;
  if (diff == 0) return l.recordingsToday;
  if (diff == 1) return l.recordingsYesterday;
  return formatDatePattern(day, day.year == now.year ? 'd MMMM' : 'd MMMM y', dateLocale(lang, l.localeName));
}
