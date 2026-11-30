import 'package:tezkor_himoya_app/core/network/api_client.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/managed_services.dart';

/// Sotuvchi xizmatlari (web `sellerServices.ts`, `marketRuntime.ts`,
/// `backend.ts`): ro'yxat, holat, o'chirish, qoidalar va buyurtma qabul qilish.
///
/// [ServiceScope] — kimning xizmatlari: o'zimniki (`/lawyers/me/services`)
/// yoki tashkilot egasi rejimida a'zoniki
/// (`/organizations/{org}/members/{member}/services`, web `scopeBase`).
class SellerServicesApi {
  const SellerServicesApi(this._api);

  final ApiClient _api;

  static const _base = '/lawyers/me/services';
  static String _id(String id) => Uri.encodeComponent(id);

  /// Xizmatlar yo'li (web `scopeBase`).
  static String baseOf(ServiceScope scope) =>
      scope.isMe ? _base : '/organizations/${_id(scope.orgId)}/members/${_id(scope.memberId)}/services';

  /// Tasdiqlangan sotuvchining xizmatlari (nofaollari bilan).
  Future<dynamic> listManaged({ServiceScope scope = ServiceScope.me}) =>
      _api.get('${baseOf(scope)}/manage', query: {'include_inactive': true});

  Future<dynamic> setStatus(String serviceId, String status, {ServiceScope scope = ServiceScope.me}) =>
      _api.patch('${baseOf(scope)}/${_id(serviceId)}/status', body: {'status': status});

  Future<dynamic> removeManaged(String serviceId, {ServiceScope scope = ServiceScope.me}) =>
      _api.delete('${baseOf(scope)}/${_id(serviceId)}');

  /// Xizmatning marketplace sozlamasi (web `updateSellerServiceConfig`):
  /// ilova faqat `{enabled}` yuboradi.
  Future<dynamic> updateConfig(String serviceId, Map<String, dynamic> body) =>
      _api.patch('/marketplace/me/services/${_id(serviceId)}/configuration', body: body);

  /// Xizmat qoidalari — sotuvchi (ijrochi) qabul qiladiganlari (web
  /// `marketRuntime.ts` `listServiceRules`): [serviceId] berilsa — shu
  /// xizmatniki (`?service_id=`), aks holda — umumiy darvoza ro'yxati.
  Future<dynamic> serviceRules({String? serviceId}) => _api.get(
    '/marketplace/service-rules',
    query: {if (serviceId != null && serviceId.isNotEmpty) 'service_id': serviceId},
  );

  /// Qoidani qabul qilish (web `acceptServiceRule`): `{device}` — qabul
  /// qilingan qurilma nomi (web: brauzer va tizim, bo'lmasa "web").
  Future<dynamic> acceptServiceRule(String ruleId, {required String device}) =>
      _api.post('/marketplace/service-rules/${_id(ruleId)}/accept', body: {'device': device});

  /// Buyurtma qabul qilish (2026-11-23, BACKEND_FIXES_LIVE "Accepting
  /// orders"): `GET /lawyers/me/accepting-orders` → `{enabled}`.
  Future<dynamic> acceptingOrders() => _api.get('/lawyers/me/accepting-orders');

  /// `PUT /lawyers/me/accepting-orders {enabled}` — pauzada sotuvchiga yangi
  /// avto-biriktirilgan buyurtma va Tezkor so'rov kelmaydi.
  Future<dynamic> setAcceptingOrders(bool enabled) =>
      _api.put('/lawyers/me/accepting-orders', body: {'enabled': enabled});
}
