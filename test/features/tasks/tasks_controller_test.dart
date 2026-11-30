import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/features/tasks/data/models/task_input.dart';
import 'package:tezkor_himoya_app/features/tasks/data/models/work_task.dart';
import 'package:tezkor_himoya_app/features/tasks/logic/tasks_controller.dart';

import '../../../test_preview/fakes/base_fakes.dart';
import '../../../test_preview/fakes/tasks_fakes.dart';
import '../calendar/calendar_test_harness.dart';

void main() {
  final now = DateTime(2026, 11, 23, 9);

  Future<(ProviderContainer, PreviewTasksRepository)> load({PreviewTasksRepository? repo}) async {
    final r = repo ?? PreviewTasksRepository(now: now);
    final c = ProviderContainer(
      retry: (_, _) => null,
      overrides: [
        sessionProvider.overrideWith(PreviewSellerSession.new),
        ...tasksPreviewOverrides(repo: r, now: now),
      ],
    );
    addTearDown(c.dispose);
    final sub = c.listen(tasksProvider, (_, _) {});
    addTearDown(sub.close);
    await c.read(tasksProvider.future);
    return (c, r);
  }

  WorkTask byId(ProviderContainer c, String id) => c.read(tasksProvider).value!.byId(id)!;

  test('holat darhol o\'zgaradi (optimistik), javobdan keyin "band" olinadi', () async {
    final (c, repo) = await load();
    repo.gate = Completer<void>();
    final f = c.read(tasksProvider.notifier).setStatus('task-passport', 'doing');
    expect(byId(c, 'task-passport').status, 'doing');
    expect(c.read(tasksProvider).value!.busy, {'task-passport'});
    // Band paytida qayta bosish e'tiborsiz.
    await c.read(tasksProvider.notifier).setStatus('task-passport', 'review');
    expect(repo.statusCalls, [('task-passport', 'doing')]);
    repo.gate!.complete();
    await f;
    expect(byId(c, 'task-passport').status, 'doing');
    expect(c.read(tasksProvider).value!.busy, isEmpty);
  });

  test('xatoda avvalgi holat qaytadi va xato tashlanadi', () async {
    final (c, repo) = await load();
    repo.failStatus = true;
    await expectLater(c.read(tasksProvider.notifier).setStatus('task-passport', 'doing'), throwsA(isA<ApiError>()));
    expect(byId(c, 'task-passport').status, 'todo');
    expect(c.read(tasksProvider).value!.readOnly, isFalse);
    expect(c.read(tasksProvider).value!.busy, isEmpty);
  });

  test('403 — faqat o\'qish: keyingi o\'zgarishlar yuborilmaydi', () async {
    final (c, repo) = await load(repo: PreviewTasksRepository(now: now, forbidMutations: true));
    await expectLater(c.read(tasksProvider.notifier).setStatus('task-claim', 'review'), throwsA(isA<ApiError>()));
    expect(byId(c, 'task-claim').status, 'doing');
    expect(c.read(tasksProvider).value!.readOnly, isTrue);
    await c.read(tasksProvider.notifier).setStatus('task-claim', 'review');
    await c.read(tasksProvider.notifier).toggleCheck('task-claim', 2);
    await c.read(tasksProvider.notifier).delete('task-claim');
    expect(repo.statusCalls, hasLength(1));
    expect(repo.checklistCalls, isEmpty);
    expect(repo.deleted, isEmpty);
  });

  test('nazorat bandi bir bosishda; xatoda qaytadi', () async {
    final (c, repo) = await load();
    await c.read(tasksProvider.notifier).toggleCheck('task-claim', 2);
    expect(byId(c, 'task-claim').checklist[2].done, isTrue);
    expect(repo.checklistCalls.single.$2[2].done, isTrue, reason: 'butun ro\'yxat yuboriladi');
    expect(repo.checklistCalls.single.$2, hasLength(4));
    repo.failCheck = true;
    await expectLater(c.read(tasksProvider.notifier).toggleCheck('task-claim', 0), throwsA(isA<ApiError>()));
    expect(byId(c, 'task-claim').checklist[0].done, isTrue, reason: 'qaytdi');
  });

  test('o\'chirish darhol; xatoda o\'z joyiga qaytadi', () async {
    final (c, repo) = await load();
    final order = c.read(tasksProvider).value!.tasks.map((t) => t.id).toList();
    repo
      ..failDelete = true
      ..gate = Completer<void>();
    final f = c.read(tasksProvider.notifier).delete('task-witness');
    expect(c.read(tasksProvider).value!.byId('task-witness'), isNull);
    repo.gate!.complete();
    await expectLater(f, throwsA(isA<ApiError>()));
    expect(c.read(tasksProvider).value!.tasks.map((t) => t.id).toList(), order);
    repo
      ..failDelete = false
      ..gate = null;
    await c.read(tasksProvider.notifier).delete('task-witness');
    expect(c.read(tasksProvider).value!.byId('task-witness'), isNull);
  });

  test('yaratish boshiga qo\'shadi; tahrir almashtiradi; muddatni olib tashlash — null', () async {
    final (c, repo) = await load();
    final created = await c.read(tasksProvider.notifier).create(const TaskInput(title: 'Yangi', priority: 'high'));
    expect(created?.id, 'task-new-1');
    expect(c.read(tasksProvider).value!.tasks.first.id, 'task-new-1');
    await c
        .read(tasksProvider.notifier)
        .save('task-claim', const TaskInput(title: 'Ariza (yangi)', clearDue: true, clearCase: true));
    expect(repo.updatedBodies.single.$2['due_date'], isNull);
    expect(repo.updatedBodies.single.$2.containsKey('due_date'), isTrue);
    expect(byId(c, 'task-claim').title, 'Ariza (yangi)');
    expect(byId(c, 'task-claim').dueDate, '');
  });

  test('403 da yaratish — faqat o\'qish rejimi yoqiladi', () async {
    final (c, _) = await load(repo: PreviewTasksRepository(now: now, forbidMutations: true));
    await expectLater(c.read(tasksProvider.notifier).create(const TaskInput(title: 'X')), throwsA(isA<ApiError>()));
    expect(c.read(tasksProvider).value!.readOnly, isTrue);
  });

  test('yangilash: so\'rovi ketayotgan vazifa mahalliy holatida qoladi', () async {
    final (c, repo) = await load();
    repo.gate = Completer<void>();
    final f = c.read(tasksProvider.notifier).setStatus('task-appeal', 'doing');
    // Server hali eski holatni qaytaradi (so'rov tugamagan).
    await c.read(tasksProvider.notifier).refresh();
    expect(byId(c, 'task-appeal').status, 'doing');
    repo.gate!.complete();
    await f;
  });

  test('kirish qoidalari', () {
    expect(tasksOpen(PreviewSellerSession().build()), isTrue);
    expect(taskCasesOpen(PreviewSellerSession().build()), isTrue);
    expect(tasksOpen(PendingSellerSession().build()), isFalse);
    expect(taskCasesOpen(PlainSellerSession().build()), isFalse);
    expect(tasksOpen(PreviewClientSession().build()), isFalse);
  });
}
