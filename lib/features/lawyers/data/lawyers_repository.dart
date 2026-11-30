import 'package:dio/dio.dart' show CancelToken;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tezkor_himoya_app/core/network/api_client.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/network/json_read.dart';
import 'package:tezkor_himoya_app/core/providers.dart';

import 'package:tezkor_himoya_app/features/lawyers/data/lawyers_api.dart';
import 'package:tezkor_himoya_app/features/lawyers/data/models/achievements_page.dart';
import 'package:tezkor_himoya_app/features/lawyers/data/models/catalog_service.dart';
import 'package:tezkor_himoya_app/features/lawyers/data/models/category_node.dart';
import 'package:tezkor_himoya_app/features/lawyers/data/models/market_ai_result.dart';
import 'package:tezkor_himoya_app/features/lawyers/data/models/market_list_page.dart';
import 'package:tezkor_himoya_app/features/lawyers/data/models/market_seller_detail.dart';
import 'package:tezkor_himoya_app/features/lawyers/data/models/market_service.dart';
import 'package:tezkor_himoya_app/features/lawyers/data/models/private_chat_room.dart';
import 'package:tezkor_himoya_app/features/lawyers/data/models/seller_rating.dart';
import 'package:tezkor_himoya_app/features/lawyers/data/models/service_category.dart';
import 'package:tezkor_himoya_app/features/lawyers/data/models/service_passport.dart';

final lawyersRepositoryProvider = Provider<LawyersRepository>((ref) => LawyersRepository(ref.watch(apiClientProvider)));

/// JSON → model. UI va controllerlar faqat shu klassni ko'radi.
class LawyersRepository {
  LawyersRepository(ApiClient client) : _api = LawyersApi(client);

  final LawyersApi _api;

  /// Bir sahifa (100 qator). Faqat tasdiqlangan sotuvchilar qaytadi.
  Future<MarketListPage> sellers({required int offset, required String sort, required bool includeMeta}) async =>
      MarketListPage.fromJson(await _api.sellers(offset: offset, sort: sort, includeMeta: includeMeta));

  /// AI qidiruv natijasi. Yo'l backendda yo'q bo'lsa (404 detail'siz, 405,
  /// 501) [ApiError.isRouteMissing] bilan xato tashlanadi — chaqiruvchi
  /// funksiyani sessiya davomida o'chiradi. [cancelToken] bekor qilinsa —
  /// [ApiError.isAborted].
  Future<MarketAiResult> aiSearch(
    String query, {
    String region = '',
    String sellerType = '',
    CancelToken? cancelToken,
  }) async => MarketAiResult.fromJson(
    await _api.aiSearch(query: query, region: region, sellerType: sellerType, cancelToken: cancelToken),
    query: query,
  );

  Future<List<CategoryNode>> categoryTree() async => CategoryNode.treeFromJson(await _api.categoryTree());

  /// Hamma xizmat kategoriyasi (saralash va ko'rinishi — [ServiceCategory.visible]).
  Future<List<ServiceCategory>> serviceCategories() async =>
      ServiceCategory.listFromJson(await _api.serviceCategories());

  /// Kategoriya xizmatlari — katalogdan (mutaxassislar ro'yxatiga bog'liq
  /// emas, 2026-11-21, MOBILE §10): backend bergan `services_url`, bo'lmasa
  /// `/services?category_id=<id>&catalog_only=true&summary=true`. Hujjat
  /// shabloni qatorlari va nofaollari tashlanadi ([CatalogService.offerable]).
  Future<List<CatalogService>> categoryServices(ServiceCategory category) async {
    final uri = Uri.parse(
      category.servicesUrl.isNotEmpty
          ? category.servicesUrl
          : '/services?category_id=${Uri.encodeQueryComponent(category.id)}&catalog_only=true&summary=true',
    );
    return CatalogService.listFromJson(await _api.catalogServices(uri.path, uri.queryParameters));
  }

  /// Tezkor navbatchi advokat katalogidagi xizmat turlari (`services[].key`,
  /// masalan `chat_consultation`).
  Future<Set<String>> dutyServiceKinds() async => {
    for (final s in mapList(dict(await _api.dutyCatalog())['services'], dict))
      if (str(s['key']).trim() case final key when key.isNotEmpty) key,
  };

  /// Profil + sharhlar. 404 — topilmadi.
  Future<MarketSellerDetail> seller(String userId) async =>
      MarketSellerDetail.fromJson(dict(await _api.seller(userId)));

  Future<List<MarketService>> sellerServices(String userId) async => mapList(
    listFrom(await _api.sellerServices(userId), const ['items']),
    MarketService.fromJson,
  ).where((s) => s.id.isNotEmpty).toList();

  Future<AchievementsPage> achievements(String userId, {int offset = 0, int limit = 20}) async =>
      AchievementsPage.fromJson(await _api.achievements(userId, offset: offset, limit: limit));

  Future<SellerRating> rating(String userId) async => SellerRating.fromJson(dict(await _api.rating(userId)));

  /// Mavjud xususiy chat. Web kabi har qanday xato "xona yo'q" deb olinadi.
  Future<PrivateChatRoom?> privateChat(String sellerUserId) async {
    try {
      return PrivateChatRoom.fromJsonOrNull(await _api.privateChat(sellerUserId));
    } on ApiError catch (e) {
      if (e.isAborted) rethrow;
      return null;
    }
  }

  /// Xizmat pasporti; 404 — pasport yo'q (null). Boshqa xato — tashlanadi.
  Future<ServicePassport?> servicePassport(String serviceId) async {
    try {
      return ServicePassport.fromJson(await _api.servicePassport(serviceId));
    } on ApiError catch (e) {
      if (e.isNotFound) return null;
      rethrow;
    }
  }
}
