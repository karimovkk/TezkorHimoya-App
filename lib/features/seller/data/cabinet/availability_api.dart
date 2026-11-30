import 'package:tezkor_himoya_app/core/network/api_client.dart';

/// Ish vaqti va javob muddatlari: `GET/PUT /lawyers/me/availability`.
class AvailabilityApi {
  const AvailabilityApi(this._api);

  final ApiClient _api;

  Future<dynamic> get() => _api.get('/lawyers/me/availability');

  Future<dynamic> put(Map<String, dynamic> body) => _api.put('/lawyers/me/availability', body: body);
}
