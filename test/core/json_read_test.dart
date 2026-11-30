import 'package:flutter_test/flutter_test.dart';
import 'package:tezkor_himoya_app/core/network/json_read.dart';
import 'package:tezkor_himoya_app/core/network/paged.dart';

void main() {
  test('pick skips null and blank values', () {
    expect(pick({'access_token': '', 'token': 'abc'}, ['access_token', 'token']), 'abc');
    expect(pick({'a': null}, ['a', 'b']), isNull);
  });

  test('numbers and bools', () {
    expect(numOf('12.5'), 12.5);
    expect(intOf('7'), 7);
    expect(numOf('x', 3), 3);
    expect(boolOf('true'), isTrue);
    expect(boolOf(1), isTrue);
    expect(boolOf(null, true), isTrue);
  });

  test('listFrom finds nested lists', () {
    expect(listFrom({'items': [1, 2]}, ['items', 'data']), [1, 2]);
    expect(listFrom([3], ['items']), [3]);
    expect(listFrom({'rooms': [4]}, ['items', 'rooms']), [4]);
    expect(listFrom(null, ['items']), isEmpty);
  });

  test('strList trims and drops empties', () {
    expect(strList([' a ', '', null, 'b']), ['a', 'b']);
    expect(strList('not a list'), isEmpty);
  });

  test('dateOf: seconds, ms and naive ISO as UTC', () {
    expect(dateOf(0), isNull);
    expect(dateOf(1700000000)!.millisecondsSinceEpoch, 1700000000000);
    expect(dateOf(1700000000000)!.millisecondsSinceEpoch, 1700000000000);
    final d = dateOf('2026-11-13 10:00:00.123456')!;
    expect(d.isUtc, isTrue);
    expect(d.hour, 10);
  });

  test('Page.from reads items/total and estimates hasMore', () {
    final p = Page.from({'items': [{'id': 1}], 'total': 5}, (j) => j['id'], offset: 0);
    expect(p.items, [1]);
    expect(p.hasMore, isTrue);
    final q = Page.from([{'id': 1}, {'id': 2}], (j) => j['id'], limit: 2);
    expect(q.hasMore, isTrue);
    final r = Page.from([{'id': 1}], (j) => j['id'], limit: 2);
    expect(r.hasMore, isFalse);
  });
}
