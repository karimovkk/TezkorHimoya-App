// "Natijalarim" sahifasi ma'lumoti (sof funksiya va provayder): mijozlar
// buyurtmalardan bosh sahifa kartasidagi qoida bilan yig'iladi (son mos),
// ism — backend bergani (o'ylab topilmaydi), telefon — faqat server ochgan
// bo'lsa, so'nggi buyurtma va sana; buyurtmalar — eng yangisi birinchi;
// havoladagi bo'lim; tasdiqlanmagan hisobda — so'rovsiz; qisqa ro'yxatda —
// qo'shimcha so'rovsiz; xato; tortib yangilash. Tarmoq yo'q (soxta API).
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/models/seller_order.dart';
import 'package:tezkor_himoya_app/features/seller/logic/cabinet/seller_results.dart';
import 'package:tezkor_himoya_app/features/seller/logic/cabinet/seller_stats.dart';

import '../home/seller_home_fixtures.dart';
import '../work/work_fakes.dart';
import 'seller_results_fixtures.dart';
import 'seller_stats_fixtures.dart';

final _now = DateTime(2026, 11, 21, 15, 30);

List<SellerOrder> _sample() => [for (final j in resultsSampleOrders(_now)) SellerOrder.fromJson(j)];

ProviderContainer _container(FakeWorkApi api, {bool limited = false}) {
  final c = ProviderContainer(
    retry: (_, _) => null,
    overrides: [
      ...homeOverrides(api, () => HomeSession(homeSessionState(limited: limited))),
      sellerStatsClockProvider.overrideWithValue(() => _now),
    ],
  );
  addTearDown(c.dispose);
  c.listen(sellerResultsProvider, (_, _) {});
  return c;
}

Future<AsyncValue<SellerResults>> _settle(ProviderContainer c) async {
  for (var i = 0; i < 30; i++) {
    await pumpEventQueue();
  }
  return c.read(sellerResultsProvider);
}

void main() {
  group('SellerResultsTab.of — the link value', () {
    test('known names open their tab, anything else — overview', () {
      expect(SellerResultsTab.of('clients'), SellerResultsTab.clients);
      expect(SellerResultsTab.of('orders'), SellerResultsTab.orders);
      expect(SellerResultsTab.of('rating'), SellerResultsTab.rating);
      for (final s in ['', 'Rating', 'x', null]) {
        expect(SellerResultsTab.of(s), SellerResultsTab.overview, reason: '$s');
      }
    });
  });

  group('sellerResultsOf — lists behind the home cards', () {
    test('the same numbers as the home cards; lists have exactly that many rows', () {
      final orders = _sample();
      final r = sellerResultsOf(orders, viewerId: 'u-advocate', now: _now);
      final s = sellerStatsOf(orders, viewerId: 'u-advocate', now: _now);
      expect(r.stats, s);
      expect(r.orders, hasLength(s.orders.value));
      expect(r.clients, hasLength(s.clients.value));
      expect(r.orders.length, 8, reason: 'the order waiting for the payment is not taken');
      expect(r.clients.length, 5);
    });

    test('orders: newest first, unknown dates at the end, no duplicates', () {
      final orders = [
        resultsOrder(id: 'a', at: daysAgo(_now, 10)),
        resultsOrder(id: 'b', at: null),
        resultsOrder(id: 'c', at: daysAgo(_now, 1)),
        resultsOrder(id: 'a', at: daysAgo(_now, 10)),
        resultsOrder(id: 'd', at: daysAgo(_now, 5), status: 'cancelled'),
      ];
      final r = sellerResultsOf(orders, viewerId: 'u-me', now: _now);
      expect([for (final o in r.orders) o.id], ['c', 'a', 'b']);
    });

    test('clients: the latest order first, its id and date; the count of orders', () {
      final r = sellerResultsOf(_sample(), viewerId: 'u-advocate', now: _now);
      expect([for (final c in r.clients) c.key], ['u:u-k', 'u:u-t', 'u:u-s', 'u:u-x', 'u:u-r']);
      final k = r.clients.first;
      expect(k.name, 'Karimova Dilfuza');
      expect(k.orders, 3);
      expect(k.lastOrderId, 'r1');
      expect(k.lastWorkId, 'MP-r1');
      expect(k.lastAt, daysAgo(_now, 1).toUtc());
      expect(r.clients[1].orders, 2);
    });

    test('name as the backend gives it: the newest non-empty one; none — empty (never invented)', () {
      final r = sellerResultsOf(
        [
          resultsOrder(id: 'n1', at: daysAgo(_now, 1), clientId: 'u-1'),
          resultsOrder(id: 'n2', at: daysAgo(_now, 4), clientId: 'u-1', client: 'Aliyev Sardor'),
          resultsOrder(id: 'n3', at: daysAgo(_now, 2), clientId: 'u-2'),
        ],
        viewerId: 'u-me',
        now: _now,
      );
      expect(r.clients.map((c) => (c.key, c.name)), [('u:u-1', 'Aliyev Sardor'), ('u:u-2', '')]);
    });

    test('phone only when the server opened it (hidden or missing — empty)', () {
      final r = sellerResultsOf(_sample(), viewerId: 'u-advocate', now: _now);
      final byKey = {for (final c in r.clients) c.key: c};
      expect(byKey['u:u-k']!.phone, '+998901234567');
      expect(byKey['u:u-s']!.phone, isEmpty, reason: 'phone_visible: false');
      expect(byKey['u:u-t']!.phone, isEmpty, reason: 'no phone in the data');
    });

    test('a client without an id or a name is its own row (as on the home card)', () {
      final r = sellerResultsOf(
        [resultsOrder(id: 'q1', at: daysAgo(_now, 1)), resultsOrder(id: 'q2', at: daysAgo(_now, 2))],
        viewerId: 'u-me',
        now: _now,
      );
      expect(r.clients.map((c) => c.key), ['o:q1', 'o:q2']);
      expect(r.stats.clients.value, 2);
    });
  });

  group('sellerResultsProvider', () {
    test('limited account: empty, nothing is requested', () async {
      final api = homeApi(orders: resultsSampleOrders(_now));
      final c = _container(api, limited: true);
      expect(await _settle(c), const AsyncData(SellerResults.empty));
      expect(api.calls, isEmpty);
    });

    test('a short list: from the home list, no extra pages; the rating from the backend', () async {
      final api = homeApi(
        orders: resultsSampleOrders(_now),
        extra: {
          'GET /marketplace/me/rating': (_, _) => const {
            'rating_status': 'rated',
            'public_rating': 4.8,
            'reviews_count': 17,
          },
        },
      );
      final c = _container(api);
      final r = (await _settle(c)).value!;
      expect(r.orders, hasLength(8));
      expect(r.clients, hasLength(5));
      expect(r.stats.rating, const SellerStatsRating.rated(4.8, reviews: 17));
      expect(api.count('GET /marketplace/me/orders'), 1, reason: 'the home page list only');
    });

    test('the list could not be read: an error (the page shows "Retry"); retry reads it again', () async {
      var fail = true;
      final api = FakeWorkApi({
        'GET /marketplace/me/orders': (_, _) {
          if (fail) throw ApiError(500);
          return {'items': resultsSampleOrders(_now), 'count': 9};
        },
        'GET /orders': (_, _) => const {'items': <Object>[]},
      });
      final c = _container(api);
      expect((await _settle(c)).hasError, isTrue);
      fail = false;
      c.read(sellerResultsProvider.notifier).retry();
      final r = await _settle(c);
      expect(r.value?.orders, hasLength(8));
    });

    test('live: an order that changed its state on the home list changes on the page too', () async {
      var status = 'in_progress';
      final api = FakeWorkApi({
        'GET /marketplace/me/orders': (_, _) => {
          'items': [resultsOrderJson(id: 'z1', at: daysAgo(_now, 1), clientId: 'u-1', status: status)],
          'count': 1,
        },
        'GET /orders': (_, _) => const {'items': <Object>[]},
      });
      final c = _container(api);
      expect((await _settle(c)).value!.orders.single.status, 'in_progress');
      status = 'completed';
      await c.read(sellerResultsProvider.notifier).refresh();
      expect((await _settle(c)).value!.orders.single.status, 'completed');
    });

    test('pull to refresh: the list and the rating are read again', () async {
      final api = homeApi(
        orders: resultsSampleOrders(_now),
        extra: {
          'GET /marketplace/me/rating': (_, _) => const {'rating_status': 'unrated'},
        },
      );
      final c = _container(api);
      await _settle(c);
      final lists = api.count('GET /marketplace/me/orders');
      final ratings = api.count('GET /marketplace/me/rating');
      await c.read(sellerResultsProvider.notifier).refresh();
      await _settle(c);
      expect(api.count('GET /marketplace/me/orders'), greaterThan(lists));
      expect(api.count('GET /marketplace/me/rating'), greaterThan(ratings));
      expect(c.read(sellerResultsProvider).value?.stats.rating, SellerStatsRating.unrated);
    });
  });
}
