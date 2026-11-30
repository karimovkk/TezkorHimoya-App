import 'package:tezkor_himoya_app/core/network/api_client.dart';

/// Shoshilinch yuridik yordam HTTP chaqiruvlari — faqat [ApiClient] orqali.
/// Ilova yangi murojaat yubormaydi: faqat mavjud murojaatlar o'qiladi.
class SosApi {
  SosApi(this._api);

  final ApiClient _api;

  /// `GET /sos/me` (2026-11-23) — mijozning murojaatlari, yangisi birinchi:
  /// `{items, total, limit, offset, has_more}`.
  Future<dynamic> mine({int limit = 20, int offset = 0}) =>
      _api.get('/sos/me', query: {'limit': limit, 'offset': offset});
}
