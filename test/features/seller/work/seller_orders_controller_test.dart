import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/models/checklist_upload.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/models/seller_order.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/models/work_upload.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/offers_api.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/seller_orders_api.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/seller_orders_repository.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/seller_order_controller.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/seller_orders_controller.dart';

import 'work_fakes.dart';

/// Server ro'yxati: [rows] dan `offset`/`limit` bo'yicha bo'lak. [gate]
/// berilgan `offset` javobi u ochilguncha kutadi.
FakeWorkApi _listApi(List<Map<String, dynamic>> rows, {Map<int, Completer<void>> gates = const {}}) => FakeWorkApi({
  'GET /marketplace/me/orders': (_, q) async {
    final offset = q!['offset'] as int;
    final limit = q['limit'] as int;
    final gate = gates[offset];
    if (gate != null && !gate.isCompleted) await gate.future;
    return {'items': rows.skip(offset).take(limit).toList(), 'count': rows.length};
  },
  'GET /orders': (_, _) => const {'orders': []},
});

List<Map<String, dynamic>> _rows(int n) => [
  for (var i = 0; i < n; i++) {'id': 'mo-$i', 'status': 'paid', 'payment_status': 'paid'},
];

Future<SellerOrdersController> _open(ProviderContainer c) async {
  c.listen(sellerOrdersProvider, (_, _) {});
  await c.read(sellerOrdersProvider.future);
  return c.read(sellerOrdersProvider.notifier);
}

List<String> _ids(ProviderContainer c) => c.read(sellerOrdersProvider).value!.items.map((o) => o.id).toList();

void main() {
  group('SellerOrdersController', () {
    test('parallel refreshes join: one request in flight and one trailing refresh (no request storm)', () async {
      final api = _listApi(_rows(3));
      final c = workContainer(api);
      final n = await _open(c);
      final before = api.count('GET /marketplace/me/orders');
      // Bir nechta kartaning muddati birga tugadi: besh marta yangilash so'raldi.
      await Future.wait([for (var i = 0; i < 5; i++) n.refresh()]);
      for (var i = 0; i < 5; i++) {
        await pumpEventQueue();
      }
      expect(api.count('GET /marketplace/me/orders') - before, 2, reason: 'one in flight + one trailing');
      expect(_ids(c), ['mo-0', 'mo-1', 'mo-2']);
    });

    test('yangilash ochilgan sahifalarni ham qayta o\'qiydi (ro\'yxat qisqarmaydi)', () async {
      final api = _listApi(_rows(45));
      final c = workContainer(api);
      final n = await _open(c);
      await n.loadMore();
      expect(_ids(c).length, 40);

      await n.refresh();
      final s = c.read(sellerOrdersProvider).value!;
      expect(s.items.length, 40);
      expect(s.pagedCount, 40);
      expect(s.hasMore, isTrue);

      await n.loadMore();
      expect(_ids(c), [for (var i = 0; i < 45; i++) 'mo-$i']);
      expect(c.read(sellerOrdersProvider).value!.hasMore, isFalse);
    });

    test('yangilash paytida kelgan eski loadMore javobi tashlanadi', () async {
      final gate = Completer<void>();
      final api = _listApi(_rows(45), gates: {40: gate});
      final c = workContainer(api);
      final n = await _open(c);
      await n.loadMore();

      final more = n.loadMore(); // offset 40 — javob kutmoqda
      await n.refresh(); // shu orada ro'yxat qayta o'qiladi
      gate.complete();
      await more;

      final s = c.read(sellerOrdersProvider).value!;
      expect(s.loadingMore, isFalse);
      expect(s.pagedCount, 40);
      expect(_ids(c), [for (var i = 0; i < 40; i++) 'mo-$i']);

      await n.loadMore();
      expect(_ids(c), [for (var i = 0; i < 45; i++) 'mo-$i']);
    });
  });

  test('SellerOrderController: qayta o\'qishda yo\'qolgan buyurtma — SellerOrderNotFound', () async {
    var gone = false;
    final api = FakeWorkApi({
      'GET /marketplace/me/orders/mo-1': (_, _) => gone
          ? throw ApiError.fromResponse(404, {
              'detail': {'code': 'marketplace_order_not_found'},
            })
          : {
              'id': 'mo-1',
              'status': 'assigned',
              'details': {'assignment_status': 'waiting_seller_response'},
            },
      'POST /orders/mo-1/decline': (_, _) {
        gone = true;
        return const <String, dynamic>{};
      },
    });
    final c = workContainer(api);
    c.listen(sellerOrderProvider('mo-1'), (_, _) {});
    await c.read(sellerOrderProvider('mo-1').future);

    await c.read(sellerOrderProvider('mo-1').notifier).decline(reasonCode: 'busy');
    expect(c.read(sellerOrderProvider('mo-1')).error, isA<SellerOrderNotFound>());
  });

  test('PUT dalil fayli ApiClient.upload orqali yuklanadi (forma har urinishda yangi)', () async {
    const path = '/marketplace/orders/mo-1/checklist/i1/evidence';
    final api = FakeWorkApi({
      'UPLOAD PUT $path': (_, _) => {'file_id': 'f-1', 'file_name': 'akt.pdf'},
    });
    final repo = SellerOrdersRepository(SellerOrdersApi(api), OffersApi(api));
    final ref = await repo.uploadEvidence(
      SellerOrder.fromJson({'id': 'mo-1', 'secure_chat_room_id': 'room-1'}),
      ChecklistUpload.tryParse({'url': path, 'method': 'put'}),
      const WorkUpload(name: 'akt.pdf', size: 3, bytes: [1, 2, 3]),
      '',
    );
    expect(ref.id, 'f-1');
    expect(api.calls, ['UPLOAD PUT $path']);
    final up = api.uploads.single;
    expect(up.method, 'PUT');
    expect(identical(up.form(), up.form()), isFalse);
  });
}
