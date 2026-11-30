import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:tezkor_himoya_app/core/recording/pcm_fifo.dart';

Int16List _seq(int from, int n) => Int16List.fromList(List.generate(n, (i) => from + i));

void main() {
  test('adds and takes in order, summing into the accumulator', () {
    final f = PcmFifo(16)..add(_seq(1, 5));
    final acc = Int32List(5)..fillRange(0, 5, 100);
    expect(f.takeInto(acc, 3), 3);
    expect(acc.toList(), [101, 102, 103, 100, 100]);
    expect(f.length, 2);
    expect(f.takeInto(acc, 10, offset: 3), 2);
    expect(acc.toList(), [101, 102, 103, 104, 105]);
    expect(f.isEmpty, isTrue);
  });

  test('wraps around the ring and grows without losing order', () {
    final f = PcmFifo(16);
    final acc = Int32List(64);
    var next = 0;
    var expected = 0;
    for (var round = 0; round < 20; round++) {
      final n = 7 + round % 5;
      f.add(_seq(next, n));
      next += n;
      final take = round.isEven ? 5 : 9;
      acc.fillRange(0, acc.length, 0);
      final got = f.takeInto(acc, take);
      for (var i = 0; i < got; i++) {
        expect(acc[i], expected++, reason: 'round $round');
      }
    }
    // Grows past the initial capacity.
    f.add(_seq(next, 1000));
    expect(f.length, greaterThan(1000));
  });

  test('dropOldest drops from the front; clear empties', () {
    final f = PcmFifo()..add(_seq(0, 10));
    f.dropOldest(4);
    final acc = Int32List(6);
    expect(f.takeInto(acc, 6), 6);
    expect(acc.first, 4);
    f.add(_seq(0, 3));
    f.clear();
    expect(f.length, 0);
    f.dropOldest(5);
    expect(f.length, 0);
  });
}
