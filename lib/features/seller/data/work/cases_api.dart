import 'package:tezkor_himoya_app/core/network/api_client.dart';

import 'package:tezkor_himoya_app/features/seller/data/work/work_paths.dart';

/// Advokat ishlari (page_id: `lawyer_works`).
///
/// Web: `getMyCases`, `updateCase`, `getLawyerClients`, `updateOrderStatus`,
/// `getOrderStatusHistory` (`law/lib/services/backend.ts`).
class CasesApi {
  const CasesApi(this._api);

  final ApiClient _api;

  /// `GET /lawyers/me/cases`.
  Future<dynamic> list() => _api.get('/lawyers/me/cases');

  /// `PATCH /cases/{id}` `{status, stage?, next_action?}`.
  Future<dynamic> update(String caseId, Map<String, dynamic> body) => _api.patch('/cases/${enc(caseId)}', body: body);

  /// `GET /lawyers/me/clients` (mijoz ismlari uchun).
  Future<dynamic> clients() => _api.get('/lawyers/me/clients');

  /// `GET /orders/{id}/status-history`.
  Future<dynamic> orderHistory(String orderId) => _api.get('/orders/${enc(orderId)}/status-history');

  /// `PATCH /orders/{id}/status` `{status, note?}`.
  Future<dynamic> moveOrder(String orderId, Map<String, dynamic> body) =>
      _api.patch('/orders/${enc(orderId)}/status', body: body);
}
