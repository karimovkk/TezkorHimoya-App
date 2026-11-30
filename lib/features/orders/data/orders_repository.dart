import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/network/api_client.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/network/json_read.dart';
import 'package:tezkor_himoya_app/core/providers.dart';

import 'package:tezkor_himoya_app/features/orders/data/models/market_order.dart';
import 'package:tezkor_himoya_app/features/orders/data/models/order_result_file.dart';
import 'package:tezkor_himoya_app/features/orders/data/order_paths.dart';
import 'package:tezkor_himoya_app/features/orders/data/orders_api.dart';

/// Buyurtmalar sahifasi: elementlar, umumiy son va "yana bormi".
typedef OrdersPage = ({List<MarketOrder> items, int total, bool hasMore});

final ordersRepositoryProvider = Provider<OrdersRepository>(
  (ref) => OrdersRepository(OrdersApi(ref.watch(apiClientProvider))),
);

/// JSON → model va amal yo'llari.
class OrdersRepository {
  const OrdersRepository(this._api);

  final OrdersApi _api;

  static const pageSize = 20;

  /// Tafsilot yo'li yo'q bo'lsa, ro'yxatdan qidirish: 50 tadan, ko'pi bilan 10 sahifa.
  static const _findPageSize = 50;
  static const _findMaxPages = 10;

  /// `GET /marketplace/me/orders?role_view=client&limit&offset`. Javob massiv
  /// yoki `{items, count}`; `count` ba'zan faqat sahifadagi son bo'ladi.
  Future<OrdersPage> list({required int offset, int limit = pageSize}) async {
    final res = await _api.list(limit: limit, offset: offset);
    final items = mapList(
      listFrom(res, const ['items']),
      (j) => MarketOrder.fromJson(j),
    ).where((o) => o.id.isNotEmpty).toList();
    final count = intOf(dict(res)['count'], items.length);
    final total = count > offset + items.length ? count : offset + items.length;
    final hasMore = items.length >= limit && (count > offset + items.length || count <= items.length);
    return (items: items, total: total, hasMore: hasMore);
  }

  /// Buyurtma tafsiloti. null — topilmadi (kodli 404). Yo'l yo'q bo'lsa
  /// (405 yoki kodsiz "Not Found") ro'yxatdan qidiriladi.
  ///
  /// Web: `loadMarketplaceOrder`.
  Future<MarketOrder?> detail(String id) async {
    try {
      final hit = _orderIn(await _api.detail(id), id);
      if (hit != null) return MarketOrder.fromJson(hit);
    } on ApiError catch (e) {
      final routeMissing = e.isRouteMissing && e.errorCode.isEmpty;
      if (e.isNotFound && !routeMissing) return null;
      if (!routeMissing) rethrow;
    }
    return _findInPages(id);
  }

  /// Javob `{order: {...}}`, buyurtmaning o'zi yoki `{items: [...]}` bo'lishi mumkin.
  static Map<String, dynamic>? _orderIn(Object? body, String id) {
    final d = dict(body);
    final inner = dict(d['order']);
    final direct = inner.isNotEmpty ? inner : d;
    if (str(direct['id'] ?? direct['order_id']) == id) return direct;
    for (final x in listOf(d['items'])) {
      final m = dict(x);
      if (str(m['id'] ?? m['order_id']) == id) return m;
    }
    return null;
  }

  Future<MarketOrder?> _findInPages(String id) async {
    final seen = <String>{};
    var offset = 0;
    for (var page = 0; page < _findMaxPages; page++) {
      final r = await list(offset: offset, limit: _findPageSize);
      for (final o in r.items) {
        if (o.id == id) return o;
      }
      final repeated = r.items.any((o) => seen.contains(o.id));
      seen.addAll(r.items.map((o) => o.id));
      offset += _findPageSize;
      if (repeated || r.items.length < _findPageSize || !r.hasMore) break;
    }
    return null;
  }

  /// Bekor qilish (`cancel_url` yoki `/marketplace/me/orders/{id}/cancel`).
  Future<void> cancel(MarketOrder o, String reason) => _api.postReason(
    orderActionPath(
      o.urls.cancel,
      '/marketplace/me/orders/${Uri.encodeComponent(o.id)}/cancel',
      allow: OrderActionTail.cancel,
    ),
    reason,
  );

  /// Ish boshlangandan keyin bekor qilishni so'rash (call-markaz ko'radi).
  Future<void> requestCancellationReview(MarketOrder o, String reason) => _api.postReason(
    orderActionPath(
      o.urls.cancellationReview,
      '/marketplace/orders/${Uri.encodeComponent(o.id)}/cancellation-review',
      allow: OrderActionTail.cancellationReview,
    ),
    reason,
  );

  /// Baholash (1–5, izoh bilan).
  Future<void> rate(MarketOrder o, {required int rating, required String comment}) => _api.rate(
    orderActionPath(
      o.ratingUrl,
      '/marketplace/me/orders/${Uri.encodeComponent(o.id)}/rating',
      allow: OrderActionTail.rating,
    ),
    rating: rating,
    comment: comment,
  );

  /// Shikoyat (kamida 10 belgi).
  Future<void> complain(MarketOrder o, String reason) => _api.postReason(
    orderActionPath(
      o.complaint.url,
      '/marketplace/me/orders/${Uri.encodeComponent(o.id)}/complaint',
      allow: OrderActionTail.complaint,
    ),
    reason,
  );

  /// Call-markaz taklifiga javob (`reassign`), izoh ixtiyoriy.
  Future<void> chooseResolution(
    MarketOrder o, {
    required String choice,
    required String reason,
    required String idemKey,
  }) => _api.chooseResolution(o.id, choice: choice, reason: reason, idemKey: idemKey);

  /// Natija fayli. Havola backend yo'li bo'lmasa — null (token begona
  /// manzilga yuborilmaydi).
  Future<DownloadedFile?> downloadResult(OrderResultFile f) async {
    final path = orderDownloadPath(f.downloadUrl);
    if (path == null) return null;
    return _api.download(path);
  }
}
