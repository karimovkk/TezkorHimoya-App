import 'package:tezkor_himoya_app/core/network/api_client.dart';

/// Marketplace buyurtmalari API'si (mijoz ko'rinishi). Faqat HTTP.
///
/// Web: `law/lib/services/marketplace.ts` (`listMarketplaceOrdersPage`,
/// `getMarketplaceOrder`, `cancelMarketplaceOrder`, `rateMarketplaceOrder`,
/// `fileOrderComplaint`), `marketRuntime.ts` (`requestCancellationReview`) va
/// `resolution.ts` (`chooseOrderResolution`).
/// `GET /orders` va `GET /clients/me/works` bu yerda ishlatilmaydi.
class OrdersApi {
  const OrdersApi(this._api);

  final ApiClient _api;

  Future<dynamic> list({required int limit, required int offset}) =>
      _api.get('/marketplace/me/orders', query: {'role_view': 'client', 'limit': limit, 'offset': offset});

  Future<dynamic> detail(String id) => _api.get('/marketplace/me/orders/${Uri.encodeComponent(id)}');

  /// Amal yo'liga (tekshirilgan) `{reason}` yuboradi: bekor qilish, bekor
  /// qilishni so'rash, shikoyat.
  Future<dynamic> postReason(String path, String reason) => _api.post(path, body: {'reason': reason.trim()});

  Future<dynamic> rate(String path, {required int rating, required String comment}) =>
      _api.post(path, body: {'rating': rating, 'comment': comment.trim()});

  /// Call-markaz taklifiga mijoz javobi (`reassign`). Har amal
  /// o'z `Idempotency-Key` i bilan (takror kalit — `idempotent_replay`).
  Future<dynamic> chooseResolution(
    String id, {
    required String choice,
    required String reason,
    required String idemKey,
  }) => _api.post(
    '/marketplace/me/orders/${Uri.encodeComponent(id)}/resolution',
    body: {'choice': choice, 'reason': reason.trim()},
    headers: {'Idempotency-Key': idemKey},
  );

  /// Natija fayli (Bearer bilan).
  Future<DownloadedFile> download(String path) => _api.download(path);
}
