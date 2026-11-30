import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/network/json_read.dart';
import 'package:tezkor_himoya_app/core/providers.dart';

import 'package:tezkor_himoya_app/features/tasks/data/models/task_case.dart';
import 'package:tezkor_himoya_app/features/tasks/data/models/task_input.dart';
import 'package:tezkor_himoya_app/features/tasks/data/models/work_task.dart';
import 'package:tezkor_himoya_app/features/tasks/data/tasks_api.dart';

final tasksRepositoryProvider = Provider<TasksRepository>(
  (ref) => TasksRepository(TasksApi(ref.read(apiClientProvider))),
);

/// Vazifalar: JSON → modellar. O'zgartiruvchi so'rovlar javobdagi vazifani
/// qaytaradi (javobda `id` bo'lmasa — null; chaqiruvchi o'z nusxasini qoldiradi).
class TasksRepository {
  TasksRepository(this._api);

  final TasksApi _api;

  /// Ro'yxat `items`, `data` yoki `tasks` ichida keladi.
  Future<List<WorkTask>> list() async => [
    for (final t in mapList(listFrom(await _api.list(), const ['items', 'data', 'tasks']), WorkTask.fromJson))
      if (t.id.isNotEmpty) t,
  ];

  Future<WorkTask?> create(TaskInput input) async => _task(await _api.create(input.toCreateJson()));

  Future<WorkTask?> update(String id, TaskInput input) async => _task(await _api.update(id, input.toUpdateJson()));

  /// Faqat nazorat ro'yxati (bandni bir bosishda belgilash).
  Future<WorkTask?> setChecklist(String id, List<TaskCheckItem> checklist) async => _task(
    await _api.update(id, {
      'checklist': [for (final c in checklist) c.toJson()],
    }),
  );

  Future<WorkTask?> setStatus(String id, String status) async => _task(await _api.status(id, status));

  Future<void> delete(String id) async {
    await _api.delete(id);
  }

  /// Advokatning ishlari (vazifani bog'lash uchun).
  Future<List<TaskCase>> cases() async => [
    for (final c in mapList(listFrom(await _api.cases(), const ['cases', 'items', 'data']), TaskCase.fromJson))
      if (c.id.isNotEmpty) c,
  ];

  /// Advokatning mijozlari (vazifani mijozga bog'lash uchun).
  Future<List<TaskClient>> clients() async => [
    for (final c in listFrom(await _api.clients(), const ['items', 'data', 'clients'])) ?TaskClient.fromJson(dict(c)),
  ];

  static WorkTask? _task(Object? body) {
    final d = dict(body);
    final inner = dict(d['task']);
    final t = WorkTask.fromJson(inner.isNotEmpty && str(d['id']).isEmpty ? inner : d);
    return t.id.isEmpty ? null : t;
  }
}
