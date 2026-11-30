import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/categories_api.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/category_node.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/category_override.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/service_category.dart';

/// Xizmat kategoriyalari.
class CategoriesRepository {
  const CategoriesRepository(this._api);

  final CategoriesApi _api;

  /// Kategoriyalar, admin sozlamalari bilan: yashirilganlari olib tashlanadi,
  /// admin nomi qo'llanadi (web `getServiceCategories`).
  Future<List<ServiceCategory>> categories() async {
    final results = await Future.wait<Object?>([_api.categories(), _overrides()]);
    return CategoryOverride.apply(
      ServiceCategory.listOfJson(results[0]),
      results[1] as Map<String, CategoryOverride>? ?? const {},
    );
  }

  Future<List<CategoryNode>> tree() async => CategoryNode.listOfJson(await _api.tree());

  /// Siyosatni o'qib bo'lmasa — sozlamasiz davom etiladi (web ham shunday).
  Future<Map<String, CategoryOverride>> _overrides() async {
    try {
      return CategoryOverride.mapOf(await _api.policies());
    } on ApiError {
      return const {};
    }
  }
}
