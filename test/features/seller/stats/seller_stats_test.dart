// "Natijalarim" hisobi (sof funksiyalar) va provayderlar: "olingan" buyurtma
// qoidasi, turli mijozlar (id, ism, noma'lum), 8 haftalik trend (mahalliy
// kunlar, oy chegarasi, kelajak va noma'lum sana), reyting (backendniki,
// "Yangi", xato), uzun ro'yxatni o'qish chegaralari va so'rovlar soni:
// tasdiqlanmagan hisobda — hech narsa; qisqa ro'yxatda — qo'shimcha so'rovsiz;
// uzun ro'yxatda — 50 tadan. Tarmoq yo'q (soxta API).
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/own_rating.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/models/seller_order.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/seller_orders_repository.dart';
import 'package:tezkor_himoya_app/features/seller/logic/cabinet/seller_stats.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/seller_orders_controller.dart';

import '../home/seller_home_fixtures.dart';
import '../work/work_fakes.dart';
import 'seller_stats_fixtures.dart';

final _now = DateTime(2026, 11, 21, 15, 30);

const _rated = {'rating_status': 'rated', 'public_rating': 4.8, 'reviews_count': 17};

/// Server: [rows] dan `offset`/`limit` bo'yicha bo'lak (bosh sahifa — 20 tadan,
/// "Natijalarim" — 50 tadan). [rating] — `GET /marketplace/me/rating` javobi
/// (ApiError — tashlanadi, null — yo'l yo'q: 404). [failPages] — 50 talik
/// sahifalar xato beradi.
FakeWorkApi _api(
  List<Map<String, dynamic>> Function() rows, {
  Object? rating = _rated,
  bool Function()? failPages,
  bool Function()? failHead,
}) => FakeWorkApi({
  'GET /marketplace/me/orders': (_, q) {
    final offset = q!['offset'] as int;
    final limit = q['limit'] as int;
    if (limit == sellerStatsPageSize && (failPages?.call() ?? false)) throw ApiError(500);
    if (limit != sellerStatsPageSize && (failHead?.call() ?? false)) throw ApiError(500);
    final all = rows();
    return {'items': all.skip(offset).take(limit).toList(), 'count': all.length};
  },
  'GET /orders': (_, _) => const {'orders': <Object>[]},
  if (rating != null)
    'GET /marketplace/me/rating': (_, _) {
      if (rating is ApiError) throw rating;
      return rating;
    },
});

ProviderContainer _container(FakeWorkApi api, {bool limited = false}) {
  final c = ProviderContainer(
    retry: (_, _) => null,
    overrides: [
      ...homeOverrides(api, () => HomeSession(homeSessionState(limited: limited))),
      sellerStatsClockProvider.overrideWithValue(() => _now),
    ],
  );
  addTearDown(c.dispose);
  c.listen(sellerStatsProvider, (_, _) {});
  return c;
}

/// Hamma so'rovlar tugaguncha kutadi.
Future<AsyncValue<SellerStats>> _settle(ProviderContainer c) async {
  for (var i = 0; i < 30; i++) {
    await pumpEventQueue();
  }
  return c.read(sellerStatsProvider);
}

/// [n] ta olingan buyurtma (har biri boshqa mijoz), so'nggi kunlarda.
List<Map<String, dynamic>> _taken(int n, {int from = 0}) => [
  for (var i = from; i < from + n; i++)
    statsOrderJson(id: 'o-$i', at: daysAgo(_now, i % 50), clientId: 'u-$i', status: 'completed'),
];

OwnRating _rating(Map<String, dynamic> j) => OwnRating.fromJson(j);

void main() {
  group('sellerStatsTaken — accepted by this lawyer and paid, not cancelled', () {
    test('working, paid, finished and rated orders count', () {
      for (final s in const ['in_progress', 'paid', 'completed', 'rated', 'done', 'closed', 'cancellation_review']) {
        expect(
          sellerStatsTaken(statsOrder(id: s, status: s), 'u-me'),
          isTrue,
          reason: s,
        );
      }
    });

    test('waiting for the answer or for the payment does not count', () {
      expect(sellerStatsTaken(statsOrder(id: '1', status: 'sent_to_seller', payment: 'pending'), 'u-me'), isFalse);
      expect(sellerStatsTaken(statsOrder(id: '2', status: 'accepted', payment: 'pending'), 'u-me'), isFalse);
      expect(sellerStatsTaken(statsOrder(id: '3', status: 'pending_payment', payment: ''), 'u-me'), isFalse);
      final waiting = statsOrderJson(id: '4', status: 'assigned')
        ..['details'] = {'assignment_status': 'waiting_seller_response'};
      expect(sellerStatsTaken(SellerOrder.fromJson(waiting), 'u-me'), isFalse);
    });

    test('cancelled, declined, refunded — never', () {
      for (final s in const ['cancelled', 'canceled', 'declined', 'rejected', 'lost', 'refunded', 'refund_pending']) {
        expect(
          sellerStatsTaken(statsOrder(id: s, status: s), 'u-me'),
          isFalse,
          reason: s,
        );
      }
    });

    test('handed to another lawyer or waiting for a replacement — not mine', () {
      expect(sellerStatsTaken(statsOrder(id: '1', lawyer: 'u-other'), 'u-me'), isFalse);
      expect(sellerStatsTaken(statsOrder(id: '2', lawyer: 'u-me'), 'u-me'), isTrue);
      expect(sellerStatsTaken(statsOrder(id: '3'), 'u-me'), isTrue, reason: 'no lawyer id in the row');
      expect(sellerStatsTaken(statsOrder(id: '4', replacement: true), 'u-me'), isFalse);
    });
  });

  group('sellerStatsWeekBounds — local calendar days', () {
    test('8 weeks ending with today (tomorrow 00:00 exclusive)', () {
      final b = sellerStatsWeekBounds(_now);
      expect(b, hasLength(sellerStatsWeeks + 1));
      expect(b.last, DateTime(2026, 11, 22));
      expect(b.first, DateTime(2026, 9, 27));
      for (var i = 0; i < b.length; i++) {
        expect(b[i], DateTime(2026, 11, 22 - 7 * (8 - i)), reason: 'bound $i');
        expect((b[i].hour, b[i].minute), (0, 0));
      }
    });

    test('across a month boundary and from a UTC clock', () {
      final b = sellerStatsWeekBounds(DateTime(2026, 12, 3, 9));
      expect(b.last, DateTime(2026, 12, 4));
      expect(b[7], DateTime(2026, 11, 27));
      expect(b.first, DateTime(2026, 10, 9));
      final utc = DateTime(2026, 12, 3, 9).toUtc();
      expect(sellerStatsWeekBounds(utc), b);
    });
  });

  group('sellerStatsOf', () {
    // Haftalar: 7 — so'nggi 7 kun (bugun ham), 6 — undan oldingi 7 kun va h.k.
    final orders = [
      statsOrder(id: 'a', clientId: 'u-1', at: daysAgo(_now, 0)),
      statsOrder(id: 'b', clientId: 'u-1', at: daysAgo(_now, 30), status: 'completed'),
      statsOrder(id: 'c', clientId: 'u-2', at: daysAgo(_now, 6)),
      statsOrder(id: 'd', clientId: 'u-3', at: daysAgo(_now, 7)),
      statsOrder(id: 'e', clientId: 'u-4', at: daysAgo(_now, 100), status: 'rated'),
      statsOrder(id: 'f', client: 'Aziz Karimov', at: daysAgo(_now, 10)),
      statsOrder(id: 'g', client: '  aziz karimov ', at: daysAgo(_now, 2)),
      statsOrder(id: 'h', at: daysAgo(_now, 3)),
      statsOrder(id: 'i'),
      statsOrder(id: 'j', clientId: 'u-5', at: daysAgo(_now, 1), status: 'cancelled'),
      statsOrder(id: 'k', clientId: 'u-6', at: daysAgo(_now, 1), status: 'accepted', payment: 'pending'),
      statsOrder(id: 'a', clientId: 'u-1', at: daysAgo(_now, 0)),
      statsOrder(id: 'm', clientId: 'u-7', at: _now.add(const Duration(days: 2))),
      // Oynaning birinchi kuni (8 hafta oldin) va undan bir kun oldin.
      statsOrder(id: 'n', clientId: 'u-8', at: daysAgo(_now, 55)),
      statsOrder(id: 'p', clientId: 'u-9', at: daysAgo(_now, 56)),
    ];
    final s = sellerStatsOf(orders, viewerId: 'u-advocate', now: _now);

    test('orders: taken ones once each; weekly new orders on local days', () {
      expect(s.orders.value, 12);
      expect(s.orders.series, [1, 0, 0, 1, 0, 0, 2, 5]);
      expect(s.orders.recent, 9, reason: 'unknown and old dates are not in the window');
    });

    test('clients: distinct by id, then by name; unknown client — its own order', () {
      expect(s.clients.value, 10);
      expect(s.clients.series, [4, 4, 4, 5, 5, 5, 7, 10]);
      expect(s.clients.series.last, s.clients.value, reason: 'the line ends exactly at the value');
      expect(s.clients.recent, 7);
      expect(s.clients.value, lessThanOrEqualTo(s.orders.value));
    });

    test('a client\'s first order decides the week (growth never goes down)', () {
      for (var i = 1; i < s.clients.series.length; i++) {
        expect(s.clients.series[i], greaterThanOrEqualTo(s.clients.series[i - 1]));
      }
    });

    test('no orders — zeros, and nothing to show yet', () {
      final e = sellerStatsOf(const [], viewerId: 'u-1', now: _now, rating: SellerStatsRating.unrated);
      expect(e.clients, SellerStatsCount.zero);
      expect(e.orders, SellerStatsCount.zero);
      expect(e.isEmpty, isTrue);
      expect(e, SellerStats.empty);
      expect(e.copyWith(rating: const SellerStatsRating.rated(4)).isEmpty, isFalse);
    });

    test('capped list and the rating pass through', () {
      final c = sellerStatsOf(orders, viewerId: 'u-1', now: _now, capped: true, rating: SellerStatsRating.unknown);
      expect(c.capped, isTrue);
      expect(c.rating, SellerStatsRating.unknown);
    });
  });

  group('SellerStatsRating — the backend score, never computed in the app', () {
    test('rated: the public score, reviews and stars in halves', () {
      final r = SellerStatsRating.of(_rating(_rated));
      expect(r.kind, SellerStatsRatingKind.rated);
      expect(r.value, 4.8);
      expect(r.reviews, 17);
      expect(r.stars, 5);
      expect(SellerStatsRating.of(_rating(const {'rating_status': 'rated', 'public_rating': 4.3})).stars, 4.5);
      expect(SellerStatsRating.of(_rating(const {'rating_status': 'rated', 'public_rating': 4.2})).stars, 4);
      expect(SellerStatsRating.of(_rating(const {'rating_status': 'rated', 'public_rating': 7})).value, 5);
    });

    test('unrated (the formula\'s placeholder is not shown), no score, no profile (404) — "New"', () {
      final placeholder = {'rating_status': 'unrated', 'public_rating': 3.2, 'reviews_count': 0};
      expect(SellerStatsRating.of(_rating(placeholder)), SellerStatsRating.unrated);
      expect(SellerStatsRating.of(_rating(const {'rating_status': 'rated'})), SellerStatsRating.unrated);
      expect(
        SellerStatsRating.of(_rating(const {'rating_status': 'rated', 'public_rating': 0})).kind,
        SellerStatsRatingKind.unrated,
      );
      expect(SellerStatsRating.of(null), SellerStatsRating.unrated);
      expect(SellerStatsRating.unrated.stars, 0);
    });

    test('from the provider: loading, error ("—"), data — and never another account\'s value', () {
      SellerStatsRating of(AsyncValue<SellerOwnRating> a) => SellerStatsRating.fromAsync(a, viewer: 'u-me');
      expect(of(const AsyncLoading()), SellerStatsRating.loading);
      expect(of(AsyncError(ApiError(500), StackTrace.empty)), SellerStatsRating.unknown);
      expect(of(const AsyncData((viewer: 'u-me', rating: null))), SellerStatsRating.unrated);
      expect(of(AsyncData((viewer: 'u-me', rating: _rating(_rated)))).kind, SellerStatsRatingKind.rated);
      expect(of(AsyncData((viewer: 'u-other', rating: _rating(_rated)))), SellerStatsRating.loading);
    });
  });

  test('mergeSellerOrders: the fresh row replaces the old one, the rest stays', () {
    final merged = mergeSellerOrders(
      [statsOrder(id: '1', status: 'paid'), statsOrder(id: '2')],
      [statsOrder(id: '1', status: 'completed'), statsOrder(id: '3')],
    );
    expect({for (final o in merged) o.id: o.status}, {'1': 'completed', '2': 'in_progress', '3': 'in_progress'});
  });

  group('readAllSellerOrders — 50 per page, at most 10 pages', () {
    SellerOrdersRepository repo(FakeWorkApi api) {
      final c = ProviderContainer(overrides: workOverrides(api));
      addTearDown(c.dispose);
      return c.read(sellerOrdersRepositoryProvider);
    }

    test('stops on a short page', () async {
      final api = _api(() => _taken(120));
      final all = await readAllSellerOrders(repo(api));
      expect(all.items, hasLength(120));
      expect(all.capped, isFalse);
      expect(api.queries['GET /marketplace/me/orders']!.map((q) => (q!['offset'], q['limit'])), [
        (0, 50),
        (50, 50),
        (100, 50),
      ]);
    });

    test('a longer list stops after 10 full pages and is marked "N+"', () async {
      final api = _api(() => _taken(600));
      final all = await readAllSellerOrders(repo(api));
      expect(all.items, hasLength(500));
      expect(all.capped, isTrue);
      expect(api.count('GET /marketplace/me/orders'), 10);
    });

    test('a backend that ignores offset (repeated ids) stops at once', () async {
      final api = FakeWorkApi({
        'GET /marketplace/me/orders': (_, _) => {'items': _taken(50)},
      });
      final all = await readAllSellerOrders(repo(api));
      expect(all.items, hasLength(50));
      expect(all.capped, isFalse);
      expect(api.count('GET /marketplace/me/orders'), 2);
    });
  });

  group('sellerStatsProvider', () {
    test('unverified account: empty, and not a single request', () async {
      final api = _api(() => _taken(3));
      final c = _container(api, limited: true);
      final v = await _settle(c);
      expect(v.value, SellerStats.empty);
      expect(api.calls, isEmpty);
      await c.read(sellerStatsProvider.notifier).refresh();
      expect(api.calls, isEmpty);
    });

    test('short list: from the home list, no extra request; the rating from the backend', () async {
      final api = _api(() => _taken(5));
      final c = _container(api);
      final s = (await _settle(c)).requireValue;
      expect(s.orders.value, 5);
      expect(s.clients.value, 5);
      expect(s.rating, const SellerStatsRating.rated(4.8, reviews: 17));
      expect(s.capped, isFalse);
      expect(api.count('GET /marketplace/me/orders'), 1);
      expect(api.queries['GET /marketplace/me/orders']!.single!['limit'], SellerOrdersRepository.pageSize);
      expect(api.count('GET /marketplace/me/rating'), 1);
    });

    test('short list stays live: a new order on the home list updates the cards without paging', () async {
      var rows = _taken(5);
      final api = _api(() => rows);
      final c = _container(api);
      await _settle(c);
      rows = [...rows, statsOrderJson(id: 'new', at: _now, clientId: 'u-new')];
      await c.read(sellerOrdersProvider.notifier).refresh();
      final s = (await _settle(c)).requireValue;
      expect(s.orders.value, 6);
      expect(s.orders.series.last, greaterThanOrEqualTo(1));
      final limits = api.queries['GET /marketplace/me/orders']!.map((q) => q!['limit']);
      expect(limits, everyElement(SellerOrdersRepository.pageSize), reason: 'no 50-row pages');
    });

    test('long list: read once in pages of 50, merged with the live first page', () async {
      final api = _api(() => _taken(75));
      final c = _container(api);
      final s = (await _settle(c)).requireValue;
      expect(s.orders.value, 75);
      expect(s.clients.value, 75);
      final q = api.queries['GET /marketplace/me/orders']!.map((q) => (q!['offset'], q['limit'])).toList();
      expect(q, [(0, 20), (0, 50), (50, 50)]);
    });

    test('long list stays live: a new order on the first page counts at once, without paging again', () async {
      final base = _taken(75);
      var head = base;
      final api = FakeWorkApi({
        'GET /marketplace/me/orders': (_, q) {
          final offset = q!['offset'] as int;
          final limit = q['limit'] as int;
          final rows = limit == sellerStatsPageSize ? base : head;
          return {'items': rows.skip(offset).take(limit).toList(), 'count': rows.length};
        },
        'GET /orders': (_, _) => const {'orders': <Object>[]},
        'GET /marketplace/me/rating': (_, _) => _rated,
      });
      final c = _container(api);
      expect((await _settle(c)).requireValue.orders.value, 75);
      head = [statsOrderJson(id: 'fresh', at: _now, clientId: 'u-fresh'), ...base];
      await c.read(sellerOrdersProvider.notifier).refresh();
      final s = (await _settle(c)).requireValue;
      expect(s.orders.value, 76);
      expect(s.clients.value, 76);
      expect(api.queries['GET /marketplace/me/orders']!.where((q) => q!['limit'] == 50), hasLength(2));
    });

    test('rating: no profile (404) — "New"; an error — only the rating card shows "—"', () async {
      final none = _container(_api(() => _taken(2), rating: null));
      expect((await _settle(none)).requireValue.rating, SellerStatsRating.unrated);

      final broken = _container(_api(() => _taken(2), rating: ApiError(500)));
      final s = (await _settle(broken)).requireValue;
      expect(s.rating, SellerStatsRating.unknown);
      expect(s.orders.value, 2);
    });

    test('the home list fails with nothing cached — error; retry reads it again', () async {
      var fail = true;
      final api = _api(() => _taken(3), failHead: () => fail);
      final c = _container(api);
      final v = await _settle(c);
      expect(v.hasError, isTrue);
      expect(v.hasValue, isFalse);
      fail = false;
      c.read(sellerStatsProvider.notifier).retry();
      expect((await _settle(c)).requireValue.orders.value, 3);
    });

    test('refresh: short list — the rating only; long list — the pages again', () async {
      final short = _api(() => _taken(4));
      final c1 = _container(short);
      await _settle(c1);
      await c1.read(sellerStatsProvider.notifier).refresh();
      await _settle(c1);
      expect(short.count('GET /marketplace/me/rating'), 2);
      expect(short.count('GET /marketplace/me/orders'), 1, reason: 'the home refreshes its own list');

      final long = _api(() => _taken(75));
      final c2 = _container(long);
      await _settle(c2);
      await c2.read(sellerStatsProvider.notifier).refresh();
      await _settle(c2);
      expect(long.queries['GET /marketplace/me/orders']!.where((q) => q!['limit'] == 50), hasLength(4));
      expect(long.count('GET /marketplace/me/rating'), 2);
    });

    test('another account after logout never sees the previous one\'s rating or orders', () async {
      // Yangi hisobning reytingi va to'liq ro'yxati javobi ushlab turiladi.
      final release = Completer<void>();
      var hold = false;
      final api = FakeWorkApi({
        'GET /marketplace/me/orders': (_, q) async {
          final offset = q!['offset'] as int;
          final limit = q['limit'] as int;
          if (hold && limit == sellerStatsPageSize) await release.future;
          final all = _taken(75);
          return {'items': all.skip(offset).take(limit).toList(), 'count': all.length};
        },
        'GET /orders': (_, _) => const {'orders': <Object>[]},
        'GET /marketplace/me/rating': (_, _) async {
          if (hold) await release.future;
          return _rated;
        },
      });
      final session = HomeSession(homeSessionState());
      final c = ProviderContainer(
        retry: (_, _) => null,
        overrides: [...homeOverrides(api, () => session), sellerStatsClockProvider.overrideWithValue(() => _now)],
      );
      addTearDown(c.dispose);
      c.listen(sellerOrdersProvider, (_, _) {});
      c.listen(sellerStatsProvider, (_, _) {});
      expect((await _settle(c)).requireValue.orders.value, 75);

      // Boshqa yurist kiradi (ilova qayta ishga tushmagan): bosh sahifa ro'yxati
      // yangilandi, keshdagi reyting va to'liq ro'yxat esa oldingi hisobniki.
      hold = true;
      session.state = homeSessionState(role: 'yurist');
      await c.read(sellerOrdersProvider.future);
      await pumpEventQueue();
      expect(c.read(sellerOrdersProvider).requireValue.hasMore, isTrue);
      final during = c.read(sellerStatsProvider);
      expect(during.hasValue, isFalse, reason: 'the previous account\'s pages are never merged');
      expect(c.read(sellerOwnRatingProvider).value?.viewer, 'u-advocate', reason: 'still the old cache');
      expect(
        SellerStatsRating.fromAsync(c.read(sellerOwnRatingProvider), viewer: 'u-lawyer'),
        SellerStatsRating.loading,
      );

      release.complete();
      final s = (await _settle(c)).requireValue;
      expect(s.orders.value, 75);
      expect(s.rating.kind, SellerStatsRatingKind.rated);
      expect(c.read(sellerOwnRatingProvider).requireValue.viewer, 'u-lawyer');
      expect(c.read(sellerStatsPagesProvider).requireValue.viewer, 'u-lawyer');
    });

    test('a failed refresh keeps the numbers on screen and reports the error', () async {
      var fail = false;
      final api = _api(() => _taken(75), failPages: () => fail);
      final c = _container(api);
      final before = (await _settle(c)).requireValue;
      fail = true;
      await expectLater(c.read(sellerStatsProvider.notifier).refresh(), throwsA(isA<ApiError>()));
      final after = await _settle(c);
      expect(after.value, before);
    });
  });
}
