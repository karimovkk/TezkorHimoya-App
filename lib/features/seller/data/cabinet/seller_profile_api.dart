import 'package:tezkor_himoya_app/core/network/api_client.dart';

/// Sotuvchining kasbiy profili: `GET/PUT /lawyers/me`.
class SellerProfileApi {
  const SellerProfileApi(this._api);

  final ApiClient _api;

  Future<dynamic> getMe() => _api.get('/lawyers/me');

  Future<dynamic> putMe(Map<String, dynamic> body) => _api.put('/lawyers/me', body: body);
}
