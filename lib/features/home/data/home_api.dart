import 'package:tezkor_himoya_app/core/network/api_client.dart';

/// Bosh sahifa HTTP chaqiruvlari (faqat [ApiClient] orqali).
///
/// Web: `components/portal/dash/ClientHome.tsx` (`listMarketplaceOrders("client")`,
/// `listMarketplace({sort: "recommended"})`).
class HomeApi {
  const HomeApi(this._api);

  final ApiClient _api;

  /// Mijozning marketplace buyurtmalari ("Jarayondagi ishlar").
  Future<dynamic> clientOrders() => _api.get('/marketplace/me/orders', query: {'role_view': 'client'});
}
