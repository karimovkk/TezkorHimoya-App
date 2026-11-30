import 'package:tezkor_himoya_app/core/network/api_client.dart';

/// Xizmat kategoriyalari (yutuq va tajriba formalari uchun).
class CategoriesApi {
  const CategoriesApi(this._api);

  final ApiClient _api;

  /// `GET /service-categories`.
  Future<dynamic> categories() => _api.get('/service-categories');

  /// `GET /service-categories/tree` — ildiz va subkategoriyalar.
  Future<dynamic> tree() => _api.get('/service-categories/tree');

  /// `GET /platform/policies` — admin kategoriya sozlamalari (yashirish, nom).
  Future<dynamic> policies() => _api.get('/platform/policies');
}
