import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/session/role_policy.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';

import 'package:tezkor_himoya_app/features/tasks/data/models/task_case.dart';
import 'package:tezkor_himoya_app/features/tasks/data/models/task_input.dart';
import 'package:tezkor_himoya_app/features/tasks/data/models/work_task.dart';
import 'package:tezkor_himoya_app/features/tasks/data/tasks_repository.dart';

/// Vazifalar faqat tasdiqlangan advokat/yuristga (web `PENDING_ALLOWED` da yo'q).
bool tasksOpen(SessionState s) => s.isSeller && !s.sellerLimited;

/// Vazifani ishga bog'lash va "Ishni ochish" — "Mening ishlarim" ochiq bo'lsa
/// (rol siyosati `lawyer_works` ni yopmagan). Yopiq bo'lsa so'rov yuborilmaydi.
bool taskCasesOpen(SessionState s) => tasksOpen(s) && !s.policy.hides(PageIds.lawyerWorks);

/// "Bugun" (testlarda almashtiriladi).
final tasksClockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

/// Vazifalar ro'yxati va ish holati.
class TasksState {
  const TasksState({required this.tasks, this.readOnly = false, this.busy = const {}});

  final List<WorkTask> tasks;

  /// O'zgartirish 403 qaytardi: hisob vazifalarni faqat ko'ra oladi — tahrir
  /// tugmalari chizilmaydi (web ham shunday).
  final bool readOnly;

  /// So'rovi ketayotgan vazifalar (takroriy bosish e'tiborsiz).
  final Set<String> busy;

  WorkTask? byId(String id) {
    for (final t in tasks) {
      if (t.id == id) return t;
    }
    return null;
  }

  TasksState copyWith({List<WorkTask>? tasks, bool? readOnly, Set<String>? busy}) =>
      TasksState(tasks: tasks ?? this.tasks, readOnly: readOnly ?? this.readOnly, busy: busy ?? this.busy);
}

/// Shaxsiy vazifalar (`GET /tasks/me`): bosqichni o'zgartirish, bloklash,
/// nazorat bandini belgilash va o'chirish — darhol ko'rinadi (optimistik),
/// xatoda avvalgi holat qaytadi va xato tashlanadi (ekran "Qayta urinish"ni
/// ko'rsatadi). 403 — faqat o'qish rejimi.
///
/// Web: `components/portal/TaskBoard.tsx`, `desk/apps/TasksApp.tsx`.
final tasksProvider = AsyncNotifierProvider.autoDispose<TasksController, TasksState>(TasksController.new);

class TasksController extends AsyncNotifier<TasksState> {
  TasksRepository get _repo => ref.read(tasksRepositoryProvider);

  @override
  Future<TasksState> build() async => TasksState(tasks: await _repo.list());

  /// Pastga tortib yangilash. Ro'yxat bor bo'lsa, xato tashlanadi (eski ro'yxat
  /// qoladi). So'rovi ketayotgan vazifalar mahalliy holatida qoladi.
  Future<void> refresh() async {
    try {
      final list = await _repo.list();
      if (!ref.mounted) return;
      final cur = state.value;
      if (cur == null) {
        state = AsyncData(TasksState(tasks: list));
        return;
      }
      state = AsyncData(
        cur.copyWith(
          // So'rovi ketayotgan vazifa — mahalliy nusxasi (o'chirilayotgani — yo'q).
          tasks: [
            for (final t in list)
              if (!cur.busy.contains(t.id)) t else ?cur.byId(t.id),
          ],
        ),
      );
    } catch (e, st) {
      if (!ref.mounted) return;
      if (state.hasValue) rethrow;
      state = AsyncError(e, st);
    }
  }

  /// Bosqich yoki "bloklangan" (`todo|doing|review|blocked|done`).
  Future<void> setStatus(String id, String status) async {
    final s = state.value;
    final before = s?.byId(id);
    if (s == null || before == null || s.readOnly || s.busy.contains(id)) return;
    _set(
      s.copyWith(
        tasks: _replaced(s.tasks, before.copyWith(status: status)),
        busy: {...s.busy, id},
      ),
    );
    try {
      final saved = await _repo.setStatus(id, status);
      // Javob qisman bo'lishi mumkin — faqat holati olinadi (ro'yxat va boshqalar o'zimizda).
      _done(id, (cur) => cur.copyWith(status: saved?.status ?? status));
    } catch (e) {
      _undo(id, before, e);
      rethrow;
    }
  }

  /// Nazorat bandini belgilaydi yoki belgini oladi (`PATCH /tasks/{id} {checklist}`).
  Future<void> toggleCheck(String id, int index) async {
    final s = state.value;
    final before = s?.byId(id);
    if (s == null || before == null || s.readOnly || s.busy.contains(id)) return;
    if (index < 0 || index >= before.checklist.length) return;
    final next = [
      for (var i = 0; i < before.checklist.length; i++)
        i == index ? before.checklist[i].copyWith(done: !before.checklist[i].done) : before.checklist[i],
    ];
    _set(
      s.copyWith(
        tasks: _replaced(s.tasks, before.copyWith(checklist: next)),
        busy: {...s.busy, id},
      ),
    );
    try {
      await _repo.setChecklist(id, next);
      _done(id, (cur) => cur);
    } catch (e) {
      _undo(id, before, e);
      rethrow;
    }
  }

  /// O'chiradi: ro'yxatdan darhol olinadi, xatoda o'z joyiga qaytadi.
  Future<void> delete(String id) async {
    final s = state.value;
    final before = s?.byId(id);
    if (s == null || before == null || s.readOnly || s.busy.contains(id)) return;
    final at = s.tasks.indexOf(before);
    _set(s.copyWith(tasks: [...s.tasks]..removeAt(at), busy: {...s.busy, id}));
    try {
      await _repo.delete(id);
      final cur = state.value;
      if (ref.mounted && cur != null) _set(cur.copyWith(busy: {...cur.busy}..remove(id)));
    } catch (e) {
      final cur = state.value;
      if (ref.mounted && cur != null) {
        final list = [...cur.tasks];
        if (!list.any((t) => t.id == id)) list.insert(at.clamp(0, list.length), before);
        _set(cur.copyWith(tasks: list, busy: {...cur.busy}..remove(id), readOnly: cur.readOnly || _forbidden(e)));
      }
      rethrow;
    }
  }

  /// Yangi vazifa: ro'yxat boshiga qo'shiladi, keyin ro'yxat jimgina yangilanadi.
  Future<WorkTask?> create(TaskInput input) async {
    try {
      final saved = await _repo.create(input);
      final cur = state.value;
      if (ref.mounted && cur != null && saved != null) {
        _set(cur.copyWith(tasks: [saved, ...cur.tasks.where((t) => t.id != saved.id)]));
      }
      unawaited(_quietRefresh());
      return saved;
    } catch (e) {
      _markForbidden(e);
      rethrow;
    }
  }

  /// Tahrir: javobdagi vazifa (yoki kiritilgan qiymatlar) bilan almashadi.
  Future<WorkTask?> save(String id, TaskInput input) async {
    try {
      final saved = await _repo.update(id, input);
      final cur = state.value;
      final old = cur?.byId(id);
      if (ref.mounted && cur != null && old != null) {
        _set(cur.copyWith(tasks: _replaced(cur.tasks, saved ?? _merged(old, input))));
      }
      unawaited(_quietRefresh());
      return saved ?? (old == null ? null : _merged(old, input));
    } catch (e) {
      _markForbidden(e);
      rethrow;
    }
  }

  static WorkTask _merged(WorkTask old, TaskInput input) => WorkTask(
    id: old.id,
    title: input.title.trim(),
    status: old.status,
    priority: input.priority,
    dueDate: input.dueDate,
    caseId: input.caseId.trim(),
    caseTitle: input.caseTitle.trim(),
    description: input.description.trim(),
    checklist: [
      for (final c in input.checklist)
        if (c.text.trim().isNotEmpty) TaskCheckItem(text: c.text.trim(), done: c.done),
    ],
    createdAt: old.createdAt,
    updatedAt: old.updatedAt,
  );

  Future<void> _quietRefresh() async {
    try {
      await refresh();
    } catch (_) {}
  }

  static bool _forbidden(Object e) => e is ApiError && e.isForbidden;

  void _markForbidden(Object e) {
    final cur = state.value;
    if (_forbidden(e) && ref.mounted && cur != null && !cur.readOnly) _set(cur.copyWith(readOnly: true));
  }

  void _set(TasksState s) {
    if (ref.mounted) state = AsyncData(s);
  }

  static List<WorkTask> _replaced(List<WorkTask> list, WorkTask t) => [for (final x in list) x.id == t.id ? t : x];

  /// So'rov muvaffaqiyatli: vazifaning joriy nusxasi yangilanadi, "band" belgisi olinadi.
  void _done(String id, WorkTask Function(WorkTask current) update) {
    final cur = state.value;
    if (!ref.mounted || cur == null) return;
    final t = cur.byId(id);
    _set(cur.copyWith(tasks: t == null ? cur.tasks : _replaced(cur.tasks, update(t)), busy: {...cur.busy}..remove(id)));
  }

  /// So'rov xato: avvalgi nusxa qaytadi; 403 — faqat o'qish.
  void _undo(String id, WorkTask before, Object e) {
    final cur = state.value;
    if (!ref.mounted || cur == null) return;
    _set(
      cur.copyWith(
        tasks: _replaced(cur.tasks, before),
        busy: {...cur.busy}..remove(id),
        readOnly: cur.readOnly || _forbidden(e),
      ),
    );
  }
}

/// Advokatning ishlari — vazifani bog'lash va "Ishni ochish" uchun. "Mening
/// ishlarim" yopiq bo'lsa — so'rovsiz bo'sh ro'yxat. Ochiq ishlar oldin.
final taskCasesProvider = FutureProvider.autoDispose<List<TaskCase>>((ref) async {
  if (!ref.watch(sessionProvider.select(taskCasesOpen))) return const [];
  final list = await ref.read(tasksRepositoryProvider).cases();
  return [...list.where((c) => !c.closed), ...list.where((c) => c.closed)];
});

/// Mijozlar (vazifa formasi: mijoz → uning ishi; 2026-11-26, egasi: "kalendarda vazifa qo'shishda mijozni select
/// qila olishi kerak"). Ish ro'yxati yopiq bo'lsa ham mijoz tanlanadi (ism vazifaga yoziladi). Xato — bo'sh.
final taskClientsProvider = FutureProvider.autoDispose<List<TaskClient>>((ref) async {
  if (!ref.watch(sessionProvider.select(tasksOpen))) return const [];
  try {
    final list = [...await ref.read(tasksRepositoryProvider).clients()];
    return list..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
  } catch (_) {
    return const [];
  }
});
