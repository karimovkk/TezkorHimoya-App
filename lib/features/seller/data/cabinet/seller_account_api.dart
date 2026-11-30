import 'package:tezkor_himoya_app/core/network/api_client.dart';

/// Sotuvchining hisob yozuvi va ommaviy profili (Profil tabi, "Profilni
/// tahrirlash", "Mijozlar sizni qanday ko'radi").
///
/// - `GET/PUT /clients/me` — ism, telefon, e-pochta va rasm hisob yozuvida turadi
///   (barcha rollar uchun; web `SellerProfileEditor` → `updateClientProfile`,
///   kasbiy profil esa `PUT /lawyers/me`).
/// - `GET /marketplace/lawyers/{userId}` va `.../services` — mijozlar
///   ko'radigan ommaviy profil (web `MarketplacePreview`: foydalanuvchi id si).
class SellerAccountApi {
  const SellerAccountApi(this._api);

  final ApiClient _api;

  static String _id(String id) => Uri.encodeComponent(id);

  Future<dynamic> getAccount() => _api.get('/clients/me');

  /// Qisman yangilash: faqat berilgan maydonlar (`{name?, email?, avatar_url?}`).
  Future<dynamic> updateAccount(Map<String, dynamic> patch) => _api.put('/clients/me', body: patch);

  Future<dynamic> publicProfile(String userId) => _api.get('/marketplace/lawyers/${_id(userId)}');

  Future<dynamic> publicServices(String userId) => _api.get('/marketplace/lawyers/${_id(userId)}/services');
}
