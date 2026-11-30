import 'package:tezkor_himoya_app/core/network/json_read.dart';

import 'package:tezkor_himoya_app/features/seller/data/work/models/checklist_item.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/work_json.dart';

/// Nazorat ro'yxati bajarilishi.
///
/// Web: `progressOf` (`marketRuntime.ts`), `progressOfItems`
/// (`order/checklistRules.ts`).
class ChecklistProgress {
  const ChecklistProgress({
    required this.done,
    required this.total,
    required this.requiredDone,
    required this.requiredTotal,
    required this.percent,
  });

  final num done;
  final num total;
  final num requiredDone;
  final num requiredTotal;
  final num percent;

  /// Bandlardan hisoblanadi (kutilmayotganlari — bajarilgan yoki o'tkazilgan).
  factory ChecklistProgress.ofItems(List<ChecklistItem> items) {
    final settled = items.where((i) => i.status != ChecklistStatus.pending).length;
    final required = items.where((i) => i.required).toList();
    return ChecklistProgress(
      done: settled,
      total: items.length,
      requiredDone: required.where((i) => i.status != ChecklistStatus.pending).length,
      requiredTotal: required.length,
      percent: items.isEmpty ? 0 : (settled / items.length * 100).round(),
    );
  }

  /// Server bergan qiymat (son — foiz, obyekt — maydonlar) va [top] dagi
  /// `completed_count`/`total_count`/`progress_percent`, bo'lmasa bandlardan.
  factory ChecklistProgress.parse(Object? v, List<ChecklistItem> items, [Map<String, dynamic> top = const {}]) {
    final derived = ChecklistProgress.ofItems(items);
    num pickNum(Object? val, num fallback) => numOrNull(val) ?? fallback;
    final flat = ChecklistProgress(
      done: pickNum(top['completed_count'], derived.done),
      total: pickNum(top['total_count'], derived.total),
      requiredDone: derived.requiredDone,
      requiredTotal: derived.requiredTotal,
      percent: pickNum(top['progress_percent'], derived.percent),
    );
    if (v is num && v.isFinite) {
      return ChecklistProgress(
        done: flat.done,
        total: flat.total,
        requiredDone: flat.requiredDone,
        requiredTotal: flat.requiredTotal,
        percent: v,
      );
    }
    final d = dict(v);
    if (d.isEmpty) return flat;
    return ChecklistProgress(
      done: pickNum(d['done'] ?? d['completed'] ?? d['done_count'] ?? d['completed_count'], flat.done),
      total: pickNum(d['total'] ?? d['total_count'], flat.total),
      requiredDone: pickNum(
        d['required_done'] ?? d['required_completed'] ?? d['required_completed_count'],
        derived.requiredDone,
      ),
      requiredTotal: pickNum(
        d['required_total'] ?? d['required_count'] ?? d['required_total_count'],
        derived.requiredTotal,
      ),
      percent: pickNum(d['percent'] ?? d['progress_percent'] ?? d['percentage'], flat.percent),
    );
  }

  /// Buyurtma qatoridagi qisqa ko'rinish (web `progressOfRow`); yo'q — null.
  static ChecklistProgress? ofRow(Object? v) {
    if (v is num && v.isFinite) {
      return ChecklistProgress(done: 0, total: 0, requiredDone: 0, requiredTotal: 0, percent: v);
    }
    final d = filledDict(v);
    if (d == null) return null;
    num n(List<Object?> vals) => firstFinite(vals) ?? 0;
    return ChecklistProgress(
      done: n([d['done'], d['completed'], d['done_count']]),
      total: n([d['total'], d['total_count']]),
      requiredDone: n([d['required_done'], d['required_completed']]),
      requiredTotal: n([d['required_total'], d['required_count']]),
      percent: n([d['percent'], d['progress_percent'], d['percentage']]),
    );
  }
}
