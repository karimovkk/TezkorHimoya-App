import 'package:tezkor_himoya_app/core/network/api_client.dart';

import 'package:tezkor_himoya_app/features/seller/data/work/work_paths.dart';

/// Yangi buyurtma takliflari (page_id: `opportunities`).
///
/// Web: `listOrders`, `acceptOrder`, `declineOrder` (`law/lib/services/backend.ts`).
class OffersApi {
  const OffersApi(this._api);

  final ApiClient _api;

  /// `GET /orders` (parametrsiz).
  Future<dynamic> list() => _api.get('/orders');

  /// `POST /orders/{id}/accept` (tanasiz).
  Future<dynamic> accept(String orderId) => _api.post('/orders/${enc(orderId)}/accept');

  /// `POST /orders/{id}/decline` `{reason_code, reason_text?, reason, note?}`.
  Future<dynamic> decline(String orderId, Map<String, dynamic> body) =>
      _api.post('/orders/${enc(orderId)}/decline', body: body);
}
