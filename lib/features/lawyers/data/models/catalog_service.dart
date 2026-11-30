import 'package:tezkor_himoya_app/core/network/json_read.dart';

import 'package:tezkor_himoya_app/features/lawyers/data/models/market_json.dart';

/// Katalog xizmati — kategoriyaning `services_url` dan (`GET /services?
/// category_id=…&catalog_only=true&summary=true`, 2026-11-21, MOBILE §10).
/// Mutaxassislar ro'yxatiga bog'liq emas: hech kim taklif qilmagan xizmat ham
/// keladi.
///
/// Maydonlar (web `normService`): `id`, `title` (asosan o'zbek kirillida),
/// `title_uz_latn` / `title_uz_cyrl` / `title_ru` (bo'lsa), `category_id`,
/// `category_title`,
/// `delivery_minutes`, `advokat_required`, `document_template_id` (hujjat
/// shabloni — professional xizmat emas, ro'yxatga kirmaydi), `is_active`.
///
/// Web: `law/lib/services/backend.ts` → `getMarketplaceCategoryServices`, `normService`.
class CatalogService {
  const CatalogService({
    required this.id,
    required this.title,
    required this.categoryId,
    this.titleUzLatn = '',
    this.titleUzCyrl = '',
    this.titleRu = '',
    this.categoryTitle = '',
    this.deliveryMinutes = 0,
    this.advokatRequired = false,
    this.documentTemplateId = '',
    this.isActive = true,
  });

  final String id;

  /// Backendning asosiy nomi (ko'rsatishda — ilova yozuvida).
  final String title;
  final String titleUzLatn;
  final String titleUzCyrl;
  final String titleRu;
  final String categoryId;
  final String categoryTitle;

  final num deliveryMinutes;
  final bool advokatRequired;

  /// Hujjat shabloniga bog'langan qator ('' — yo'q).
  final String documentTemplateId;
  final bool isActive;

  /// Professional xizmat: ID bor, faol, hujjat shabloni emas (web filtri).
  bool get offerable => id.isNotEmpty && isActive && documentTemplateId.isEmpty;

  factory CatalogService.fromJson(Map<String, dynamic> j) {
    final raw = str(j['title'] ?? j['name']).trim();
    final title = cleanDocTitle(raw);
    return CatalogService(
      id: str(j['id'] ?? j['service_id']).trim(),
      // UUID'dan iborat nom tozalanadi, lekin bo'sh karta qolmasin (web `serviceTitle`).
      title: title.isNotEmpty ? title : raw,
      titleUzLatn: cleanDocTitle(str(j['title_uz_latn']).trim()),
      titleUzCyrl: cleanDocTitle(str(j['title_uz_cyrl']).trim()),
      titleRu: cleanDocTitle(str(j['title_ru']).trim()),
      categoryId: str(j['category_id'] ?? j['categoryId']).trim(),
      categoryTitle: str(j['category_title']).trim(),
      deliveryMinutes: numOf(j['delivery_minutes']),
      advokatRequired: j['advokat_required'] == true,
      documentTemplateId: str(j['document_template_id']).trim(),
      isActive: j['is_active'] != false,
    );
  }

  /// Javobdagi professional xizmatlar ([offerable]) — ID bo'yicha
  /// takrorlarsiz, backend tartibida. Javob massiv yoki `{services|items|data}`.
  static List<CatalogService> listFromJson(Object? body) {
    final seen = <String>{};
    return [
      for (final x in listFrom(body, const ['services', 'items', 'data']))
        if (x is Map)
          if (CatalogService.fromJson(dict(x)) case final s when s.offerable && seen.add(s.id)) s,
    ];
  }

  @override
  String toString() => 'CatalogService($id)';
}
