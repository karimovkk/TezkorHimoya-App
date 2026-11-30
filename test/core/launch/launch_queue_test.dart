import 'package:flutter_test/flutter_test.dart';

import 'package:tezkor_himoya_app/core/launch/launch_key.dart';
import 'package:tezkor_himoya_app/core/launch/launch_queue.dart';
import 'package:tezkor_himoya_app/core/launch/launch_request.dart';

void main() {
  late DateTime now;
  late LaunchQueue q;

  setUp(() {
    now = DateTime.utc(2026, 11, 20, 9);
    q = LaunchQueue(clock: () => now);
  });

  const sos = LaunchRequest.open(LaunchKey.sos, source: LaunchSource.quickAction);
  const orders = LaunchRequest.open(LaunchKey.orders, source: LaunchSource.quickAction);

  test('one slot: the latest request wins', () {
    expect(q.offer(sos), isTrue);
    expect(q.offer(orders), isTrue);
    expect(q.pending, orders);
    expect(q.take(), orders);
    expect(q.pending, isNull);
    expect(q.take(), isNull);
  });

  test('the same request twice within 2 s is one delivery (Android cold-start quick action)', () {
    expect(q.offer(sos), isTrue);
    expect(q.take(), sos);
    now = now.add(const Duration(milliseconds: 1999));
    expect(q.offer(sos), isFalse, reason: 'already opened — no second push');
    expect(q.pending, isNull);
    now = now.add(const Duration(milliseconds: 1));
    expect(q.offer(sos), isTrue, reason: 'a real second tap');
    expect(q.pending, sos);
  });

  test('a different request inside the window is accepted', () {
    expect(q.offer(sos), isTrue);
    expect(q.offer(orders), isTrue);
    expect(q.offer(const LaunchRequest.open(LaunchKey.sos, source: LaunchSource.widget)), isTrue);
  });

  test('a pending request expires 10 minutes after it was offered', () {
    q.offer(sos);
    now = now.add(const Duration(minutes: 9, seconds: 59));
    expect(q.pending, sos);
    now = now.add(const Duration(seconds: 1));
    expect(q.pending, isNull);
    expect(q.take(), isNull);
  });

  test('clear empties the slot; forgetQuestion keeps the page but drops the question', () {
    q.offer(sos);
    q.clear();
    expect(q.pending, isNull);

    const ask = LaunchRequest.open(LaunchKey.ai, source: LaunchSource.intent, question: 'savol');
    q.offer(ask);
    now = now.add(const Duration(minutes: 5));
    q.forgetQuestion();
    expect(q.pending, const LaunchRequest.open(LaunchKey.ai, source: LaunchSource.intent));
    // Vaqti o'zgarmaydi: yana 5 daqiqadan keyin eskiradi.
    now = now.add(const Duration(minutes: 5));
    expect(q.pending, isNull);
  });
}
