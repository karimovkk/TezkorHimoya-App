import 'package:flutter_test/flutter_test.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/features/orders/data/models/market_order.dart';
import 'package:tezkor_himoya_app/features/orders/data/orders_api.dart';
import 'package:tezkor_himoya_app/features/orders/data/orders_repository.dart';

import 'order_test_app.dart';

Map<String, dynamic> _row(String id, {String status = 'in_progress'}) => {'id': id, 'status': status};

OrdersRepository _repo(FakeOrdersApi api) => OrdersRepository(OrdersApi(api));

void main() {
  group('list', () {
    test('role_view=client with limit/offset; count as the total', () async {
      final api = FakeOrdersApi({
        'GET /marketplace/me/orders': (_, q) => {
          'items': [for (var i = 0; i < 20; i++) _row('o$i')],
          'count': 45,
        },
      });
      final page = await _repo(api).list(offset: 20);
      expect(api.queries['GET /marketplace/me/orders'], {'role_view': 'client', 'limit': 20, 'offset': 20});
      expect(page.items, hasLength(20));
      expect(page.total, 45);
      expect(page.hasMore, isTrue);
    });

    test('a bare array, a short page and rows without id', () async {
      final api = FakeOrdersApi({
        'GET /marketplace/me/orders': (_, _) => [
          _row('o1'),
          {'status': 'paid'},
          {'order_id': 'o2', 'status': 'completed'},
        ],
      });
      final page = await _repo(api).list(offset: 0);
      expect(page.items.map((o) => o.id), ['o1', 'o2']);
      expect(page.hasMore, isFalse);
    });
  });

  group('detail', () {
    test('{order: {...}}, a bare order and {items: [...]} all resolve', () async {
      final shapes = <Object>[
        {'order': _row('o1')},
        _row('o1'),
        {
          'items': [_row('x'), _row('o1')],
        },
      ];
      for (final body in shapes) {
        final api = FakeOrdersApi({'GET /marketplace/me/orders/o1': (_, _) => body});
        final o = await _repo(api).detail('o1');
        expect(o?.id, 'o1', reason: '$body');
      }
    });

    test('a coded 404 is "not found" without paging the list', () async {
      final api = FakeOrdersApi({
        'GET /marketplace/me/orders/o1': (_, _) =>
            throw ApiError(404, message: 'Buyurtma topilmadi', code: 'order_not_found'),
      });
      expect(await _repo(api).detail('o1'), isNull);
      expect(api.count('GET /marketplace/me/orders'), 0);
    });

    test('a missing route (405 or a bare "Not Found") pages the list, 50 at a time', () async {
      for (final missing in [ApiError(405), ApiError(404, message: 'Not Found')]) {
        final api = FakeOrdersApi({
          'GET /marketplace/me/orders/o77': (_, _) => throw missing,
          'GET /marketplace/me/orders': (_, q) {
            final offset = q!['offset'] as int;
            return {
              'items': [for (var i = offset; i < offset + 50; i++) _row('o$i')],
              'count': 200,
            };
          },
        });
        final o = await _repo(api).detail('o77');
        expect(o?.id, 'o77');
        expect(api.count('GET /marketplace/me/orders'), 2);
        expect(api.queries['GET /marketplace/me/orders'], {'role_view': 'client', 'limit': 50, 'offset': 50});
      }
    });

    test('other errors are rethrown', () async {
      final api = FakeOrdersApi({'GET /marketplace/me/orders/o1': (_, _) => throw ApiError(500)});
      await expectLater(_repo(api).detail('o1'), throwsA(isA<ApiError>()));
    });
  });

  group('actions prefer the order\'s own URLs, but only safe backend paths', () {
    MarketOrder order(Map<String, dynamic> extra) => MarketOrder.fromJson({'id': 'o1', 'status': 'paid', ...extra});

    test('cancel_url, cancellation_review_url, rating_url and complaint.url', () async {
      final api = FakeOrdersApi({
        'POST /marketplace/me/orders/o1/cancel': (_, _) => null,
        'POST /marketplace/orders/o1/cancellation-reviews': (_, _) => null,
        'POST /marketplace/me/orders/o1/rating': (_, _) => null,
        'POST /marketplace/me/orders/o1/complaint': (_, _) => null,
      });
      final o = order({
        'cancel_url': 'https://lexgo.api.cognilabs.org/marketplace/me/orders/o1/cancel?x=1',
        'can_request_cancellation': true,
        'cancellation_review_url': '/marketplace/orders/o1/cancellation-reviews',
        'rating_url': '/marketplace/me/orders/o1/rating',
        'complaint': {'available': true, 'url': '/marketplace/me/orders/o1/complaint'},
      });
      final repo = _repo(api);
      await repo.cancel(o, ' Kerak emas ');
      await repo.requestCancellationReview(o, 'Ish boshlanmadi');
      await repo.rate(o, rating: 4, comment: ' Yaxshi ');
      await repo.complain(o, 'Natija to\'liq emas edi');
      expect(api.bodies['POST /marketplace/me/orders/o1/cancel'], {'reason': 'Kerak emas'});
      expect(api.bodies['POST /marketplace/orders/o1/cancellation-reviews'], {'reason': 'Ish boshlanmadi'});
      expect(api.bodies['POST /marketplace/me/orders/o1/rating'], {'rating': 4, 'comment': 'Yaxshi'});
      expect(api.bodies['POST /marketplace/me/orders/o1/complaint'], {'reason': 'Natija to\'liq emas edi'});
    });

    test('foreign or odd URLs fall back to the documented paths', () async {
      final api = FakeOrdersApi({
        'POST /marketplace/me/orders/o1/cancel': (_, _) => null,
        'POST /marketplace/orders/o1/cancellation-review': (_, _) => null,
        'POST /marketplace/me/orders/o1/rating': (_, _) => null,
      });
      final o = order({
        'cancel_url': '/admin/o1/cancel',
        'can_request_cancellation': true,
        'cancellation_review_url': '/marketplace/orders/../admin/cancellation-review',
        'rating_url': '/marketplace/me/orders/o1/rating/../../delete',
      });
      final repo = _repo(api);
      await repo.cancel(o, 'x');
      await repo.requestCancellationReview(o, 'Sabab bor');
      await repo.rate(o, rating: 5, comment: '');
      expect(api.calls, [
        'POST /marketplace/me/orders/o1/cancel',
        'POST /marketplace/orders/o1/cancellation-review',
        'POST /marketplace/me/orders/o1/rating',
      ]);
    });
  });
}
