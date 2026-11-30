import 'package:flutter_test/flutter_test.dart';
import 'package:tezkor_himoya_app/features/tasks/data/models/task_case.dart';
import 'package:tezkor_himoya_app/features/tasks/data/models/task_input.dart';
import 'package:tezkor_himoya_app/features/tasks/data/models/work_task.dart';
import 'package:tezkor_himoya_app/features/tasks/data/tasks_api.dart';
import 'package:tezkor_himoya_app/features/tasks/data/tasks_repository.dart';

/// So'rovlarni yozib oladigan soxta API (tarmoq yo'q).
class _FakeApi implements TasksApi {
  _FakeApi(this.reply);

  final Object? reply;
  final calls = <String>[];
  final bodies = <Map<String, dynamic>>[];

  @override
  Future<dynamic> list() async {
    calls.add('list');
    return reply;
  }

  @override
  Future<dynamic> create(Map<String, dynamic> body) async {
    calls.add('create');
    bodies.add(body);
    return reply;
  }

  @override
  Future<dynamic> update(String id, Map<String, dynamic> body) async {
    calls.add('update $id');
    bodies.add(body);
    return reply;
  }

  @override
  Future<dynamic> status(String id, String status) async {
    calls.add('status $id $status');
    return reply;
  }

  @override
  Future<dynamic> delete(String id) async => calls.add('delete $id');

  @override
  Future<dynamic> cases() async {
    calls.add('cases');
    return reply;
  }

  @override
  Future<dynamic> clients() async {
    calls.add('clients');
    return reply;
  }
}

void main() {
  group('WorkTask.fromJson (web normTask)', () {
    test('asosiy maydonlar va standart qiymatlar', () {
      final t = WorkTask.fromJson({
        'id': 't1',
        'title': '  Ariza  ',
        'status': 'Doing',
        'priority': 'HIGH',
        'due_date': '2026-11-25',
        'case_id': 'c-1',
        'case_title': 'Mehnat nizosi',
        'description': 'Tavsif',
        'checklist': [
          {'text': 'A', 'done': true},
          {'title': 'B', 'checked': false},
          {'label': 'C', 'completed': 1},
          'D',
          {'text': ''},
          '  ',
        ],
        'created_at': '2026-11-20T10:00:00Z',
      });
      expect(t.title, 'Ariza');
      expect(t.status, 'doing');
      expect(t.priority, 'high');
      expect(t.dueDate, '2026-11-25');
      expect(t.caseId, 'c-1');
      expect(t.caseTitle, 'Mehnat nizosi');
      expect(t.checklist.map((c) => c.text), ['A', 'B', 'C', 'D'], reason: 'bo\'sh bandlar tashlanadi');
      expect(t.checklist.map((c) => c.done), [true, false, true, false]);
      expect(t.checkedCount, 2);
      expect(t.createdAt, DateTime.utc(2026, 11, 20, 10));
      final empty = WorkTask.fromJson({'id': 'x', 'status': ''});
      expect(empty.status, 'todo');
      expect(empty.priority, 'medium');
      expect(empty.checklist, isEmpty);
    });

    test('payload ichidagi maydonlar va zaxira kalitlar', () {
      final t = WorkTask.fromJson({
        'id': 't2',
        'name': 'Nomli',
        'deadline': '2026-12-01T00:00:00Z',
        'case': 'Erkin ish nomi',
        'payload': {
          'priority': 'low',
          'case_id': 'c-9',
          'description': 'Payload tavsifi',
          'checklist': ['Bir', 'Ikki'],
        },
      });
      expect(t.title, 'Nomli');
      expect(t.priority, 'low');
      expect(t.dueDate, '2026-12-01', reason: 'ISO vaqtdan kun qismi');
      expect(t.caseId, 'c-9');
      expect(t.caseTitle, 'Erkin ish nomi');
      expect(t.description, 'Payload tavsifi');
      expect(t.checklist.map((c) => c.text), ['Bir', 'Ikki']);
      final caseMap = WorkTask.fromJson({
        'id': 't3',
        'case': {'id': 'c-4', 'title': 'Obyektdagi ish'},
      });
      expect(caseMap.caseId, 'c-4');
      expect(caseMap.caseTitle, 'Obyektdagi ish');
    });

    test('copyWith faqat holat va ro\'yxatni almashtiradi', () {
      final t = WorkTask.fromJson({'id': 't', 'title': 'T', 'priority': 'high'});
      final u = t.copyWith(
        status: 'done',
        checklist: const [TaskCheckItem(text: 'x', done: true)],
      );
      expect(u.status, 'done');
      expect(u.priority, 'high');
      expect(u.checklist.single.done, isTrue);
    });
  });

  group('TaskInput', () {
    const items = [TaskCheckItem(text: ' A ', done: true), TaskCheckItem(text: '  ')];

    test('yangi: bo\'sh maydonlar yuborilmaydi, bandlar qirqiladi', () {
      expect(const TaskInput(title: ' T ', checklist: items).toCreateJson(), {
        'title': 'T',
        'priority': 'medium',
        'checklist': [
          {'text': 'A', 'done': true},
        ],
      });
      expect(
        const TaskInput(
          title: 'T',
          priority: 'high',
          dueDate: '2026-11-30',
          caseId: 'c',
          caseTitle: ' Ish ',
          description: ' D ',
        ).toCreateJson(),
        {
          'title': 'T',
          'priority': 'high',
          'due_date': '2026-11-30',
          'case_id': 'c',
          'case_title': 'Ish',
          'description': 'D',
          'checklist': <Object>[],
        },
      );
    });

    test('tahrir: matnlar doim, olib tashlangan muddat va ish — null', () {
      final body = const TaskInput(title: 'T', clearDue: true, clearCase: true).toUpdateJson();
      expect(body['due_date'], isNull);
      expect(body.containsKey('due_date'), isTrue);
      expect(body.containsKey('case_id'), isTrue);
      expect(body['case_id'], isNull);
      expect(body['case_title'], '');
      expect(body['description'], '');
      final keep = const TaskInput(title: 'T').toUpdateJson();
      expect(keep.containsKey('due_date'), isFalse, reason: 'o\'zgarmagan muddat yuborilmaydi');
      expect(keep.containsKey('case_id'), isFalse);
      expect(TaskInput.titleMax, 200);
      expect(TaskInput.descriptionMax, 2000);
    });
  });

  test('TaskCase: nom, raqam va yopilganligi', () {
    final c = TaskCase.fromJson({'id': 'c', 'title': 'Ish', 'case_number': 'CASE-1', 'status': 'completed'});
    expect(c.label, 'Ish');
    expect(c.number, 'CASE-1');
    expect(c.closed, isTrue);
  });

  group('TasksRepository', () {
    test('ro\'yxat items/data/tasks ichida; id siz qatorlar tashlanadi', () async {
      for (final key in ['items', 'data', 'tasks']) {
        final list = await TasksRepository(
          _FakeApi({
            key: [
              {'id': 'a', 'title': 'A'},
              {'title': 'id yo\'q'},
            ],
          }),
        ).list();
        expect(list.map((t) => t.id), ['a'], reason: key);
      }
    });

    test('javobdagi vazifa (yoki `task` ichida); id bo\'lmasa — null', () async {
      expect((await TasksRepository(_FakeApi({'id': 'n', 'title': 'N'})).create(const TaskInput(title: 'N')))?.id, 'n');
      expect(
        (await TasksRepository(
          _FakeApi({
            'task': {'id': 'w', 'title': 'W'},
          }),
        ).setStatus('w', 'done'))?.id,
        'w',
      );
      expect(await TasksRepository(_FakeApi({'ok': true})).setStatus('w', 'done'), isNull);
    });

    test('nazorat ro\'yxati — faqat `checklist`; holat — alohida yo\'l', () async {
      final api = _FakeApi({'id': 't'});
      final repo = TasksRepository(api);
      await repo.setChecklist('t', const [TaskCheckItem(text: 'A', done: true)]);
      expect(api.bodies.single, {
        'checklist': [
          {'text': 'A', 'done': true},
        ],
      });
      await repo.setStatus('t', 'review');
      await repo.delete('t');
      expect(api.calls, ['update t', 'status t review', 'delete t']);
    });
  });
}
