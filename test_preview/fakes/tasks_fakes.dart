// Vazifalar (ish doskasi) uchun soxta ma'lumot — ko'rinish va testlar.
// Faqat vazifalar repository va soat almashtiriladi; sessiya va qolgani —
// chaqiruvchida (`base_fakes.dart`, `sellerBasePreviewOverrides()`).
// Tarmoqqa hech narsa ketmaydi; amallar xotirada bajariladi.
import 'dart:async';

import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/features/tasks/data/models/task_case.dart';
import 'package:tezkor_himoya_app/features/tasks/data/models/task_input.dart';
import 'package:tezkor_himoya_app/features/tasks/data/models/work_task.dart';
import 'package:tezkor_himoya_app/features/tasks/data/tasks_repository.dart';
import 'package:tezkor_himoya_app/features/tasks/logic/tasks_controller.dart';

/// Ishlar (ko'rinishdagi "Mening ishlarim" bilan bir xil nomlar).
const tasksPreviewCases = [
  TaskCase(
    id: 'case-court',
    title: 'Mehnat nizosi — ishga tiklash',
    number: 'CASE-2026-0412',
    status: 'court',
    clientUserId: 'u-aziz',
  ),
  TaskCase(
    id: 'case-fraud',
    title: "Firibgarlik ayblovi bo'yicha himoya",
    number: 'CASE-2026-0398',
    clientUserId: 'u-malika',
  ),
  TaskCase(id: 'case-rent', title: 'Ijara nizosi', number: 'CASE-2026-0450', clientUserId: 'u-malika'),
];

/// Mijozlar: Aziz — bitta ish, Malika — ikkita, Bobur — ishsiz.
const tasksPreviewClients = [
  TaskClient(id: 'u-aziz', name: 'Aziz Karimov'),
  TaskClient(id: 'u-bobur', name: 'Bobur Aliyev'),
  TaskClient(id: 'u-malika', name: 'Malika Sobirova'),
];

/// Xotiradagi vazifalar ([now] ga nisbatan). Chaqiruvlar yoziladi; `fail*` —
/// shu amal xato beradi, [forbidMutations] — o'zgartirishlar 403.
class PreviewTasksRepository implements TasksRepository {
  PreviewTasksRepository({
    DateTime? now,
    this.loading = false,
    bool empty = false,
    this.forbidden = false,
    this.forbidMutations = false,
    this.failStatus = false,
    this.failCheck = false,
    this.failDelete = false,
    this.saveError,
  }) : now = now ?? DateTime.now() {
    if (!empty) _tasks.addAll(_seed(this.now));
  }

  final DateTime now;
  final bool loading;

  /// `GET /tasks/me` 403.
  final bool forbidden;
  bool forbidMutations;
  bool failStatus;
  bool failCheck;
  bool failDelete;
  Object? saveError;

  /// Javob kelishini qo'lda boshqarish (testlar: optimistik holatni ko'rish).
  Completer<void>? gate;

  final _tasks = <WorkTask>[];
  int listCalls = 0;
  final statusCalls = <(String, String)>[];
  final createdBodies = <Map<String, dynamic>>[];
  final updatedBodies = <(String, Map<String, dynamic>)>[];
  final checklistCalls = <(String, List<TaskCheckItem>)>[];
  final deleted = <String>[];
  int casesCalls = 0;

  List<WorkTask> get tasks => List.unmodifiable(_tasks);

  static String _day(DateTime now, int days) {
    final d = DateTime(now.year, now.month, now.day + days);
    return '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
  }

  static List<WorkTask> _seed(DateTime now) => [
    WorkTask(
      id: 'task-claim',
      title: "Da'vo arizasini tayyorlash",
      status: 'doing',
      priority: 'high',
      dueDate: _day(now, 0),
      caseId: 'case-court',
      caseTitle: 'Mehnat nizosi — ishga tiklash',
      description:
          "Ishga tiklash va majburiy progul uchun haq undirish talabi bilan da'vo arizasi. Mehnat daftarchasi "
          "nusxasi, buyruq va ish haqi ma'lumotnomasini ilova qilish kerak.",
      checklist: const [
        TaskCheckItem(text: 'Mehnat daftarchasi nusxasi', done: true),
        TaskCheckItem(text: "Bo'shatish haqidagi buyruq", done: true),
        TaskCheckItem(text: "Ish haqi ma'lumotnomasi"),
        TaskCheckItem(text: "Davlat bojini to'lash"),
      ],
      createdAt: now.subtract(const Duration(days: 3)).toUtc(),
      updatedAt: now.subtract(const Duration(hours: 5)).toUtc(),
    ),
    WorkTask(
      id: 'task-passport',
      title: 'Mijozdan pasport nusxasini olish',
      priority: 'medium',
      dueDate: _day(now, -1),
      caseId: 'case-court',
      caseTitle: 'Mehnat nizosi — ishga tiklash',
      createdAt: now.subtract(const Duration(days: 4)).toUtc(),
    ),
    WorkTask(
      id: 'task-witness',
      title: "Sud majlisiga guvohlar ro'yxatini tasdiqlash",
      status: 'blocked',
      priority: 'high',
      dueDate: _day(now, 2),
      description: "Ikkinchi guvohning telefoni o'chiq — mijoz orqali bog'lanish kutilmoqda.",
      createdAt: now.subtract(const Duration(days: 2)).toUtc(),
    ),
    WorkTask(
      id: 'task-contract',
      title: 'Shartnoma loyihasini tekshirish',
      status: 'review',
      priority: 'medium',
      dueDate: _day(now, 5),
      caseTitle: 'Kvartira oldi-sotdi nizosi',
      checklist: const [
        TaskCheckItem(text: 'Tomonlar rekvizitlari', done: true),
        TaskCheckItem(text: 'Taraflar majburiyatlari', done: true),
        TaskCheckItem(text: 'Nizolarni hal qilish bandi', done: true),
      ],
      createdAt: now.subtract(const Duration(days: 6)).toUtc(),
    ),
    WorkTask(
      id: 'task-appeal',
      title: 'Apellyatsiya shikoyati matnini yozish',
      priority: 'low',
      createdAt: now.subtract(const Duration(days: 1)).toUtc(),
    ),
    WorkTask(
      id: 'task-proxy',
      title: 'Ishonchnomani rasmiylashtirish',
      status: 'in_progress',
      priority: 'low',
      dueDate: _day(now, 1),
      createdAt: now.subtract(const Duration(days: 1)).toUtc(),
    ),
    WorkTask(
      id: 'task-expert',
      title: "Ekspert xulosasini o'qib chiqish",
      status: 'done',
      priority: 'medium',
      dueDate: _day(now, -3),
      caseId: 'case-fraud',
      caseTitle: "Firibgarlik ayblovi bo'yicha himoya",
      createdAt: now.subtract(const Duration(days: 8)).toUtc(),
    ),
  ];

  Future<void> _wait() async {
    final g = gate;
    if (g != null) await g.future;
  }

  void _checkMutation() {
    if (forbidMutations) throw ApiError(403);
  }

  int _index(String id) => _tasks.indexWhere((t) => t.id == id);

  @override
  Future<List<WorkTask>> list() async {
    listCalls++;
    if (loading) return Completer<List<WorkTask>>().future;
    if (forbidden) throw ApiError(403);
    return List.of(_tasks);
  }

  @override
  Future<WorkTask?> create(TaskInput input) async {
    final body = input.toCreateJson();
    createdBodies.add(body);
    await _wait();
    _checkMutation();
    final err = saveError;
    if (err != null) throw err;
    final t = WorkTask.fromJson({...body, 'id': 'task-new-${createdBodies.length}', 'status': 'todo'});
    _tasks.insert(0, t);
    return t;
  }

  @override
  Future<WorkTask?> update(String id, TaskInput input) async {
    final body = input.toUpdateJson();
    updatedBodies.add((id, body));
    await _wait();
    _checkMutation();
    final err = saveError;
    if (err != null) throw err;
    final i = _index(id);
    if (i < 0) throw ApiError(404);
    final old = _tasks[i];
    final t = WorkTask.fromJson({
      'id': id,
      'status': old.status,
      ...body,
      if (body['due_date'] == null) 'due_date': '',
    });
    _tasks[i] = t;
    return t;
  }

  @override
  Future<WorkTask?> setChecklist(String id, List<TaskCheckItem> checklist) async {
    checklistCalls.add((id, checklist));
    await _wait();
    _checkMutation();
    if (failCheck) throw ApiError(500);
    final i = _index(id);
    if (i >= 0) _tasks[i] = _tasks[i].copyWith(checklist: checklist);
    return i < 0 ? null : _tasks[i];
  }

  @override
  Future<WorkTask?> setStatus(String id, String status) async {
    statusCalls.add((id, status));
    await _wait();
    _checkMutation();
    if (failStatus) throw ApiError(500);
    final i = _index(id);
    if (i >= 0) _tasks[i] = _tasks[i].copyWith(status: status);
    return i < 0 ? null : _tasks[i];
  }

  @override
  Future<void> delete(String id) async {
    deleted.add(id);
    await _wait();
    _checkMutation();
    if (failDelete) throw ApiError(500);
    _tasks.removeWhere((t) => t.id == id);
  }

  @override
  Future<List<TaskCase>> cases() async {
    casesCalls++;
    return tasksPreviewCases;
  }

  @override
  Future<List<TaskClient>> clients() async => tasksPreviewClients;
}

/// Vazifalar ko'rinishi: [repo] (bo'lmasa — yangi soxta), [now] — "bugun".
List<Override> tasksPreviewOverrides({PreviewTasksRepository? repo, DateTime? now}) => [
  tasksRepositoryProvider.overrideWithValue(repo ?? PreviewTasksRepository(now: now)),
  if (now != null) tasksClockProvider.overrideWithValue(() => now),
];
