import 'package:flutter_test/flutter_test.dart';
import 'package:tezkor_himoya_app/features/tasks/data/models/work_task.dart';
import 'package:tezkor_himoya_app/features/tasks/logic/task_rules.dart';

WorkTask _t(String id, {String status = 'todo', String priority = 'medium', String due = '', String text = ''}) =>
    WorkTask(id: id, title: id, status: status, priority: priority, dueDate: due, description: text);

void main() {
  const today = '2026-11-23';

  test('eski holatlar moslanadi (web LEGACY)', () {
    expect(TaskRules.stageOf('new'), TaskStage.todo);
    expect(TaskRules.stageOf('open'), TaskStage.todo);
    expect(TaskRules.stageOf('pending'), TaskStage.todo);
    expect(TaskRules.stageOf('blocked'), TaskStage.todo, reason: 'bloklangan — belgi, bosqich emas');
    expect(TaskRules.stageOf('in_progress'), TaskStage.doing);
    expect(TaskRules.stageOf('Active'), TaskStage.doing);
    expect(TaskRules.stageOf('quality_check'), TaskStage.review);
    expect(TaskRules.stageOf('completed'), TaskStage.done);
    expect(TaskRules.stageOf('closed'), TaskStage.done);
    expect(TaskRules.stageOf('weird'), TaskStage.todo);
    expect(TaskRules.blocked(_t('a', status: 'blocked')), isTrue);
    expect(TaskRules.blocked(_t('a')), isFalse);
  });

  test('keyingi va oldingi bosqich', () {
    expect(TaskRules.next(TaskStage.todo), TaskStage.doing);
    expect(TaskRules.next(TaskStage.doing), TaskStage.review);
    expect(TaskRules.next(TaskStage.review), TaskStage.done);
    expect(TaskRules.next(TaskStage.done), isNull);
    expect(TaskRules.previous(TaskStage.todo), isNull);
    expect(TaskRules.previous(TaskStage.done), TaskStage.review);
    expect(TaskStage.values.map((s) => s.code), ['todo', 'doing', 'review', 'done']);
  });

  test('muddati o\'tgan va filtrlar', () {
    final overdue = _t('o', due: '2026-11-22');
    final dueToday = _t('t', due: today, status: 'doing');
    final future = _t('f', due: '2026-11-30');
    final noDue = _t('n');
    final doneLate = _t('d', status: 'done', due: '2026-11-01');
    expect(TaskRules.overdue(overdue, today), isTrue);
    expect(TaskRules.overdue(doneLate, today), isFalse, reason: 'bajarilgani muddati o\'tgan emas');
    expect(TaskRules.overdue(dueToday, today), isFalse);
    final todayList = [
      for (final t in [overdue, dueToday, future, noDue, doneLate])
        if (TaskRules.inFilter(t, TaskFilter.today, today)) t.id,
    ];
    expect(todayList, ['o', 't'], reason: '"Bugun": bajarilmagan, muddati bugun yoki o\'tgan');
    expect(TaskRules.inFilter(dueToday, TaskFilter.doing, today), isTrue);
    expect(TaskRules.inFilter(doneLate, TaskFilter.done, today), isTrue);
    expect(TaskRules.filterOf(TaskStage.review), TaskFilter.review);
  });

  test('tartib: muddati o\'tganlar, muhimlik, muddat (muddatsizlar oxirida)', () {
    final sorted = TaskRules.sorted([
      _t('low-no-due', priority: 'low'),
      _t('med-later', due: '2026-12-10'),
      _t('high-later', priority: 'high', due: '2026-12-20'),
      _t('med-sooner', due: '2026-11-25'),
      _t('overdue-low', priority: 'low', due: '2026-11-01'),
      _t('med-no-due'),
    ], today);
    expect(sorted.map((t) => t.id), [
      'overdue-low',
      'high-later',
      'med-sooner',
      'med-later',
      'med-no-due',
      'low-no-due',
    ]);
  });

  test('qidiruv: nom, tavsif va ish nomi; katta-kichik harf farqsiz', () {
    const t = WorkTask(id: 'a', title: 'Da\'vo arizasi', description: 'Mehnat daftarchasi', caseTitle: 'Karimov ishi');
    expect(TaskRules.matches(t, 'ARIZA'), isTrue);
    expect(TaskRules.matches(t, 'daftar'), isTrue);
    expect(TaskRules.matches(t, 'karimov'), isTrue);
    expect(TaskRules.matches(t, 'sud'), isFalse);
    expect(TaskRules.matches(t, '  '), isTrue);
  });

  test('2026-11-24: «Hammasi» — birinchi filtr va hamma vazifa unda; havola nomlari', () {
    expect(TaskFilter.values.first, TaskFilter.all, reason: 'kirishda tanlanadigan kapsula — birinchi');
    for (final t in [_t('a', due: today), _t('b', status: 'done'), _t('c', status: 'blocked'), _t('d')]) {
      expect(TaskRules.inFilter(t, TaskFilter.all, today), isTrue);
    }
    expect(TaskRules.filterNamed('all'), TaskFilter.all);
    expect(TaskRules.filterNamed(' Today '), TaskFilter.today);
    expect(TaskRules.filterNamed('in_progress'), TaskFilter.doing);
    expect(TaskRules.filterNamed('review'), TaskFilter.review);
    expect(TaskRules.filterNamed('done'), TaskFilter.done);
    expect(TaskRules.filterNamed('task-42'), isNull, reason: 'vazifa id si — filtr emas');
    expect(TaskRules.filterNamed(''), isNull);
  });

  test('muhimlik va kun yordamchilari', () {
    expect(TaskRules.priorityRank('high'), 0);
    expect(TaskRules.priorityRank('weird'), 1);
    expect(TaskRules.priorityOf('LOW'), 'low');
    expect(TaskRules.priorityOf(''), 'medium');
    expect(TaskRules.dayKey(DateTime(2026, 1, 5)), '2026-01-05');
    expect(TaskRules.parseDay('2026-02-29'), isNull);
    expect(TaskRules.parseDay('2028-02-29'), DateTime(2028, 2, 29));
    expect(TaskRules.parseDay('2026-11-25T00:00:00Z'), isNull, reason: 'faqat kun');
  });
}
