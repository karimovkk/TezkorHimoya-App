import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/network/api_client.dart';
import 'package:tezkor_himoya_app/core/network/json_read.dart';
import 'package:tezkor_himoya_app/core/providers.dart';

/// Kalendar uchun vazifaning qisqa ko'rinishi (2026-11-25, egasi: "kalendardan o'ziga vazifa ham qo'ya olishi
/// kerak — Vazifalarim'ga bog'lab"): bo'limlar bir-birini import qilmaydi, shuning uchun kalendar `GET /tasks/me`
/// ni shu yerdan o'qiydi (faqat muddati borlari kerak). To'liq model va tahrir — `features/tasks`.
class DayTask {
  const DayTask({
    required this.id,
    required this.title,
    required this.status,
    required this.priority,
    required this.dueDate,
    this.caseTitle = '',
  });

  final String id;
  final String title;

  /// `todo`, `doing`, `review`, `blocked`, `done` (eski nomlar ham).
  final String status;
  final String priority;

  /// `YYYY-MM-DD`.
  final String dueDate;
  final String caseTitle;

  bool get done => const {'done', 'completed', 'closed'}.contains(status);
  bool get high => priority == 'high' || priority == 'urgent';

  DayTask withStatus(String s) =>
      DayTask(id: id, title: title, status: s, priority: priority, dueDate: dueDate, caseTitle: caseTitle);

  static DayTask? fromJson(Object? raw) {
    final j = dict(raw);
    final p = dict(j['payload']);
    Object? read(List<String> keys) => pick(j, keys) ?? pick(p, keys);
    final id = str(read(const ['id', 'task_id'])).trim();
    final due = str(read(const ['due_date', 'dueDate', 'deadline'])).trim();
    if (id.isEmpty || due.length < 10) return null;
    final rawCase = j['case'];
    final caseTitle = str(read(const ['case_title', 'caseTitle'])).trim();
    return DayTask(
      id: id,
      title: str(read(const ['title', 'name'])).trim(),
      status: str(read(const ['status']), 'todo').trim().toLowerCase(),
      priority: str(read(const ['priority']), 'medium').trim().toLowerCase(),
      dueDate: due.substring(0, 10),
      caseTitle: caseTitle.isNotEmpty
          ? caseTitle
          : (rawCase is Map ? str(pick(dict(rawCase), const ['title', 'case_type', 'name'])) : '').trim(),
    );
  }
}

/// Muddati bor vazifalar, kun bo'yicha (`YYYY-MM-DD` → ro'yxat). O'qib bo'lmasa (403, tarmoq) — bo'sh: kalendar
/// baribir ishlaydi, faqat vazifalarsiz.
final dayTasksProvider = FutureProvider.autoDispose<Map<String, List<DayTask>>>((ref) async {
  try {
    final body = await ref.read(apiClientProvider).get('/tasks/me');
    final out = <String, List<DayTask>>{};
    for (final raw in listFrom(body, const ['items', 'data', 'tasks'])) {
      final t = DayTask.fromJson(raw);
      if (t == null) continue;
      (out[t.dueDate] ??= []).add(t);
    }
    return out;
  } catch (_) {
    return const {};
  }
});

/// Vazifa bosqichi (kalendardagi doira: bajarildi / qayta ochish) — `PATCH /tasks/{id}/status`.
Future<void> setDayTaskStatus(ApiClient api, String id, String status) =>
    api.patch('/tasks/${Uri.encodeComponent(id)}/status', body: {'status': status});
