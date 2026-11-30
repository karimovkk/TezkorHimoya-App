import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/features/orders/logic/order_detail_controller.dart';
import 'package:tezkor_himoya_app/features/orders/logic/orders_controller.dart';
import 'package:tezkor_himoya_app/features/orders/ui/widgets/order_countdown.dart';

import '../../helpers/app_harness.dart';
import 'order_test_app.dart';

ProviderContainer _container(FakeOrdersApi api) {
  final c = ProviderContainer(retry: (retryCount, error) => null, overrides: orderOverrides(api));
  addTearDown(c.dispose);
  return c;
}

Map<String, dynamic> _row(String id, String status) => {'id': id, 'status': status, 'payment_status': 'paid'};

void main() {
  testWidgets('countdown: onExpired once per deadline; a new deadline from a refreshed order re-arms it', (tester) async {
    var fired = 0;
    late StateSetter setUntil;
    // Kelajakdagi muddat: hech narsa chaqirilmaydi.
    var until = DateTime.now().toUtc().add(const Duration(hours: 1));
    // Yangi muddat avval chiziladi (`pump()`), keyin soniyalik tekshiruv
    // o'tadi: web `useCountdown` ham yangi muddatni birinchi tikda tekshiradi.
    Future<void> deadline(DateTime next) async {
      setUntil(() => until = next);
      await tester.pump();
    }

    await tester.pumpWidget(appHarness(StatefulBuilder(builder: (context, setState) {
      setUntil = setState;
      return OrderCountdown(until: until, onExpired: () => fired++, builder: (_, left) => Text('${left.inMinutes}'));
    })));
    await tester.pump(const Duration(seconds: 3));
    expect(fired, 0);

    // Muddat o'tdi: bir marta.
    final first = DateTime.now().toUtc().subtract(const Duration(seconds: 1));
    await deadline(first);
    await tester.pump(const Duration(seconds: 1));
    expect(fired, 1);
    await tester.pump(const Duration(seconds: 5));
    expect(fired, 1);

    // Qayta o'qilgan buyurtma o'sha muddatni bersa (boshqa obyekt, hatto
    // mahalliy vaqt ko'rinishida) — takrorlanmaydi.
    await deadline(DateTime.fromMicrosecondsSinceEpoch(first.microsecondsSinceEpoch, isUtc: true));
    await tester.pump(const Duration(seconds: 3));
    await deadline(first.toLocal());
    await tester.pump(const Duration(seconds: 3));
    expect(fired, 1);

    // Yangi muddat (boshqa ijrochi yoki yangi taklif): yana bir marta.
    await deadline(first.subtract(const Duration(seconds: 1)));
    await tester.pump(const Duration(seconds: 1));
    expect(fired, 2);
    await tester.pump(const Duration(seconds: 3));
    expect(fired, 2);
    expect(find.text('0'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
  });

  test('detail: an older refresh that answers last does not overwrite the newer order', () async {
    final slow = Completer<Object?>();
    var calls = 0;
    final api = FakeOrdersApi({
      'GET /marketplace/me/orders/o1': (_, _) {
        calls++;
        // 1 — ochilish, 2 — sekin hodisa yangilanishi (eski holat), 3 — amaldan keyin.
        if (calls == 2) return slow.future;
        return _row('o1', calls == 1 ? 'in_progress' : 'cancelled');
      },
    });
    final c = _container(api);
    c.listen(orderDetailProvider('o1'), (_, _) {});
    await c.read(orderDetailProvider('o1').future);
    final n = c.read(orderDetailProvider('o1').notifier);

    final older = n.refresh();
    await n.refresh();
    expect(c.read(orderDetailProvider('o1')).value!.status, 'cancelled');

    slow.complete(_row('o1', 'in_progress'));
    await older;
    expect(c.read(orderDetailProvider('o1')).value!.status, 'cancelled');
    expect(calls, 3);
  });

  test('list: a page asked for before a refresh is dropped, not appended to the reloaded list', () async {
    final slowPage = Completer<Object?>();
    var firstPages = 0;
    final api = FakeOrdersApi({
      'GET /marketplace/me/orders': (_, q) {
        if (q?['offset'] != 0) return slowPage.future;
        final tag = firstPages++ == 0 ? 'old' : 'new';
        return {
          'items': [for (var i = 0; i < 20; i++) _row('$tag-$i', 'paid')],
          'count': 40,
        };
      },
    });
    final c = _container(api);
    c.listen(ordersProvider, (_, _) {});
    await c.read(ordersProvider.future);
    final n = c.read(ordersProvider.notifier);

    final more = n.loadMore();
    expect(c.read(ordersProvider).value!.loadingMore, isTrue);
    await n.refresh();

    slowPage.complete({
      'items': [for (var i = 20; i < 40; i++) _row('old-$i', 'paid')],
      'count': 40,
    });
    await more;
    final s = c.read(ordersProvider).value!;
    expect(s.items.map((o) => o.id), [for (var i = 0; i < 20; i++) 'new-$i']);
    expect(s.loadingMore, isFalse);
    expect(s.moreError, isNull);
    expect(s.hasMore, isTrue);
  });
}
