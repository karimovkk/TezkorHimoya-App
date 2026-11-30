import 'package:tezkor_himoya_app/features/tasks/data/models/work_task.dart';

/// Vazifa bosqichi (web doskasidagi to'rt ustun). "Bloklangan" — bosqich
/// emas, belgi: bunday vazifa "Bajarilishi kerak"da turadi.
enum TaskStage {
  todo('todo'),
  doing('doing'),
  review('review'),
  done('done');

  const TaskStage(this.code);

  /// Backend holati.
  final String code;
}

/// Ro'yxat filtri (kapsulalar): «Hammasi» (kirishda tanlangan — 2026-11-24,
/// egasi: "avtomatik filtr yonishi kerak emas, hammasini ko'rsatsin"),
/// "Bugun" va to'rt bosqich.
enum TaskFilter { all, today, overdue, todo, doing, review, done }

/// Muddat guruhi: muddati o'tgan, bugun, 7 kun ichida, keyinroq, muddatsiz, bajarildi.
enum TaskTime { overdue, today, week, later, noDue, done }

/// Vazifa qoidalari (web `TaskBoard.tsx`, `desk/apps/TasksApp.tsx` bilan bir xil).
abstract final class TaskRules {
  /// Eski va boshqa nomlar → bosqich (web `LEGACY`); noma'lumi — `todo`.
  static TaskStage stageOf(String status) => switch (status.trim().toLowerCase()) {
    'doing' || 'in_progress' || 'active' => TaskStage.doing,
    'review' || 'quality_check' => TaskStage.review,
    'done' || 'completed' || 'closed' => TaskStage.done,
    _ => TaskStage.todo,
  };

  static bool blocked(WorkTask t) => t.status.trim().toLowerCase() == 'blocked';

  static bool open(WorkTask t) => stageOf(t.status) != TaskStage.done;

  /// Muddati o'tgan (bajarilmagan va muddat bugundan oldin).
  static bool overdue(WorkTask t, String todayKey) =>
      open(t) && t.dueDate.isNotEmpty && t.dueDate.compareTo(todayKey) < 0;

  /// Muddati bugun.
  static bool dueToday(WorkTask t, String todayKey) => t.dueDate == todayKey;

  /// Keyingi bosqich (bitta asosiy amal): Boshlash → Tekshiruvga → Bajarildi.
  static TaskStage? next(TaskStage s) => switch (s) {
    TaskStage.todo => TaskStage.doing,
    TaskStage.doing => TaskStage.review,
    TaskStage.review => TaskStage.done,
    TaskStage.done => null,
  };

  /// Oldingi bosqich ("orqaga qaytarish").
  static TaskStage? previous(TaskStage s) => switch (s) {
    TaskStage.todo => null,
    TaskStage.doing => TaskStage.todo,
    TaskStage.review => TaskStage.doing,
    TaskStage.done => TaskStage.review,
  };

  /// Muhimlik tartibi: yuqori 0, o'rta 1, past 2 (noma'lumi — o'rta).
  static int priorityRank(String p) => switch (p.trim().toLowerCase()) {
    'high' => 0,
    'low' => 2,
    _ => 1,
  };

  /// Muhimlik qiymati formada (noma'lumi — o'rta).
  static String priorityOf(String p) => switch (p.trim().toLowerCase()) {
    'high' => 'high',
    'low' => 'low',
    _ => 'medium',
  };

  static bool inFilter(WorkTask t, TaskFilter f, String todayKey) => switch (f) {
    TaskFilter.all => true,
    // Web ish stolidagi "Bugun": bajarilmagan va muddati bugun yoki o'tgan.
    TaskFilter.today => open(t) && t.dueDate.isNotEmpty && t.dueDate.compareTo(todayKey) <= 0,
    TaskFilter.overdue => overdue(t, todayKey),
    TaskFilter.todo => stageOf(t.status) == TaskStage.todo,
    TaskFilter.doing => stageOf(t.status) == TaskStage.doing,
    TaskFilter.review => stageOf(t.status) == TaskStage.review,
    TaskFilter.done => stageOf(t.status) == TaskStage.done,
  };

  /// Bosqichning filtri.
  static TaskFilter filterOf(TaskStage s) => switch (s) {
    TaskStage.todo => TaskFilter.todo,
    TaskStage.doing => TaskFilter.doing,
    TaskStage.review => TaskFilter.review,
    TaskStage.done => TaskFilter.done,
  };

  /// Tartib: muddati o'tganlar, keyin muhimlik, keyin muddat (muddatsizlar oxirida).
  static List<WorkTask> sorted(Iterable<WorkTask> tasks, String todayKey) {
    final out = tasks.toList();
    out.sort((a, b) {
      final o = (overdue(a, todayKey) ? 0 : 1) - (overdue(b, todayKey) ? 0 : 1);
      if (o != 0) return o;
      final p = priorityRank(a.priority) - priorityRank(b.priority);
      if (p != 0) return p;
      final da = a.dueDate.isEmpty ? '9' : a.dueDate;
      final db = b.dueDate.isEmpty ? '9' : b.dueDate;
      return da.compareTo(db);
    });
    return out;
  }

  /// Qidiruv: nom, tavsif va ish nomi bo'yicha (katta-kichik harf farqsiz).
  static bool matches(WorkTask t, String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return true;
    return '${t.title} ${t.description} ${t.caseTitle}'.toLowerCase().contains(q);
  }

  /// Havoladagi filtr nomi (`?focus=`): `all`, `today`, `todo`, `doing`
  /// (`in_progress`), `review`, `done`; boshqasi (masalan, vazifa id si) —
  /// null. Havolasiz sahifa doim «Hammasi» bilan ochiladi.
  static TaskFilter? filterNamed(String s) => switch (s.trim().toLowerCase()) {
    'all' => TaskFilter.all,
    'today' => TaskFilter.today,
    'overdue' => TaskFilter.overdue,
    'todo' => TaskFilter.todo,
    'doing' || 'in_progress' => TaskFilter.doing,
    'review' => TaskFilter.review,
    'done' => TaskFilter.done,
    _ => null,
  };

  /// Ro'yxat guruhi (2026-11-26, A variant): muddat bo'yicha.
  static TaskTime timeOf(WorkTask t, String todayKey, String weekKey) {
    if (!open(t)) return TaskTime.done;
    if (t.dueDate.isEmpty || parseDay(t.dueDate) == null) return TaskTime.noDue;
    if (t.dueDate.compareTo(todayKey) < 0) return TaskTime.overdue;
    if (t.dueDate == todayKey) return TaskTime.today;
    if (t.dueDate.compareTo(weekKey) <= 0) return TaskTime.week;
    return TaskTime.later;
  }

  /// `YYYY-MM-DD` (mahalliy kun).
  static String dayKey(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  /// `YYYY-MM-DD` → kun (noto'g'ri bo'lsa null).
  static DateTime? parseDay(String text) {
    final m = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(text.trim());
    if (m == null) return null;
    final mo = int.parse(m.group(2)!);
    final day = DateTime(int.parse(m.group(1)!), mo, int.parse(m.group(3)!));
    return day.month == mo ? day : null;
  }
}
