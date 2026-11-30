import 'package:flutter_test/flutter_test.dart';
import 'package:tezkor_himoya_app/features/tasks/data/models/task_input.dart';
import 'package:tezkor_himoya_app/features/tasks/data/models/work_task.dart';

/// MD 2026-11-26 §1: vazifa mijozga `client_user_id` bilan bog'lanadi (ishsiz ham).
void main() {
  test('create sends client_user_id without a case; no client name in case_title', () {
    const input = TaskInput(title: 'Hujjat', clientUserId: 'u-bobur');
    final j = input.toCreateJson();
    expect(j['client_user_id'], 'u-bobur');
    expect(j.containsKey('case_id'), isFalse);
    expect(j.containsKey('case_title'), isFalse);
  });

  test('patch: another client clears the old case in the same request; clearing both sends nulls', () {
    const moved = TaskInput(title: 'T', clientUserId: 'u-new', clearCase: true);
    expect(moved.toUpdateJson()['client_user_id'], 'u-new');
    expect(moved.toUpdateJson().containsKey('case_id'), isTrue);
    expect(moved.toUpdateJson()['case_id'], isNull);

    const cleared = TaskInput(title: 'T', clearCase: true, clearClient: true);
    final j = cleared.toUpdateJson();
    expect(j['case_id'], isNull);
    expect(j.containsKey('client_user_id'), isTrue);
    expect(j['client_user_id'], isNull);

    const untouched = TaskInput(title: 'T');
    expect(untouched.toUpdateJson().containsKey('client_user_id'), isFalse);
  });

  test('response reads client_user_id and client_name', () {
    final t = WorkTask.fromJson({'id': 't1', 'title': 'X', 'client_user_id': 'u-1', 'client_name': 'Aziz'});
    expect(t.clientUserId, 'u-1');
    expect(t.clientName, 'Aziz');
    expect(t.copyWith(status: 'done').clientName, 'Aziz');
  });
}
