import 'package:tezkor_himoya_app/core/network/json_read.dart';

import 'package:tezkor_himoya_app/features/calendar/data/models/calendar_event.dart';
import 'package:tezkor_himoya_app/features/calendar/data/models/day_text.dart';

/// Protsessual muddat turi (`POST /calendar/deadline-calculator` `kind`):
/// backend qoidasi — apellyatsiya 1 oy, hujjat topshirish 10 kun, shikoyat
/// 30 kun, umumiy 7 kun.
enum DeadlineKind {
  appeal('appeal'),
  document('document'),
  complaint('complaint'),
  general('general');

  const DeadlineKind(this.code);

  /// Backend qiymati.
  final String code;
}

/// Muddat kalkulyatori javobi: oxirgi kun va (so'ralgan bo'lsa) yaratilgan
/// kalendar yozuvi (1 kun oldin eslatma bilan).
///
/// Web: `calculateDeadline` (`law/lib/services/backend.ts`).
class DeadlineResult {
  const DeadlineResult({required this.kind, required this.baseDate, required this.deadline, this.event});

  final String kind;

  /// Asos sana (`YYYY-MM-DD`, server qaytargani).
  final String baseDate;

  /// Oxirgi muddat — mahalliy kun (vaqtsiz); o'qib bo'lmasa null.
  final DateTime? deadline;

  /// Kalendarga qo'shilgan yozuv (qo'shilmagan bo'lsa null).
  final CalendarEvent? event;

  factory DeadlineResult.fromJson(Map<String, dynamic> j) {
    final ev = dict(j['event']);
    return DeadlineResult(
      kind: str(j['kind']).trim(),
      baseDate: str(pick(j, const ['base_date', 'baseDate'])).trim(),
      deadline: dayFromText(str(pick(j, const ['deadline', 'deadline_date', 'due_date']))),
      event: ev.isEmpty ? null : CalendarEvent.fromJson(ev),
    );
  }
}
