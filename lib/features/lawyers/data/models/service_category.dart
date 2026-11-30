import 'package:tezkor_himoya_app/core/network/json_read.dart';

import 'package:tezkor_himoya_app/features/lawyers/data/models/market_json.dart';

/// Xizmat kategoriyasi — "Xizmatlar" sahifasidagi karta
/// (`GET /marketplace/service-categories`, ommaviy, tekis ro'yxat; 2026-11-21
/// dan katalogning hamma kategoriyasi — avval `[]` edi, MOBILE §10).
///
/// Maydonlar: `id`, `slug`, `title` (asosan o'zbek kirillida — ko'rsatishda
/// `serverI18n`/`serverText`), `title_i18n`/`description_i18n` (`uz_latn`,
/// `uz_cyrl` — bo'lsa), `description`, `parent_id`, `sort_order`,
/// `is_active`, `services_count`, `discovery_terms`, `services_url`
/// (kategoriya xizmatlari manzili). Javob massiv yoki `{categories|items|data}`.
///
/// Web: `law/lib/services/backend.ts` → `getMarketplaceServiceCategories`.
class ServiceCategory {
  const ServiceCategory({
    required this.id,
    required this.slug,
    required this.title,
    required this.description,
    required this.parentId,
    required this.sortOrder,
    required this.isActive,
    required this.servicesCount,
    required this.discoveryTerms,
    this.titleI18n = const {},
    this.descriptionI18n = const {},
    this.servicesUrl = '',
  });

  final String id;
  final String slug;
  final String title;
  final String description;
  final String parentId;
  final num sortOrder;
  final bool isActive;

  /// Backend sanagan xizmatlar soni; null — javobda yo'q (eski backend).
  final int? servicesCount;

  /// Qidiruv uchun qo'shimcha so'zlar (kirill va lotin).
  final List<String> discoveryTerms;

  /// Nom va tavsif tarjimalari (`uz_latn`, `uz_cyrl`, …; bo'sh qiymatlarsiz).
  final Map<String, String> titleI18n;
  final Map<String, String> descriptionI18n;

  /// Kategoriya xizmatlari manzili — faqat backendning o'z katalog yo'li
  /// ([catalogPath]: `/services?` bilan boshlanadi); '' — yo'q (zaxira
  /// manzil — `LawyersRepository.categoryServices`).
  final String servicesUrl;

  /// Javobdagi manzil faqat backendning katalog yo'li bo'lsa olinadi: [prefix]
  /// bilan boshlanadi, `..` yo'q, `//` bilan boshlanmaydi (boshqa hostga
  /// so'rov ketmasin). Web: `backend.ts` → `catalogPath`.
  static String catalogPath(String url, {String prefix = '/services?'}) {
    final u = url.trim();
    return u.startsWith(prefix) && !u.contains('..') && !u.startsWith('//') ? u : '';
  }

  /// Shoshilinch yordam (SOS) kategoriyasi kaliti: kartasi xizmatlar o'rniga
  /// SOS sahifasini ochadi.
  static const sosKey = 'shoshilinch_yordam_sos';

  /// Slug'dan barqaror kalit (belgi rasmi va bosh sahifa havolalari uchun).
  String get key => keyOf(slug);

  bool get isSos => key == sosKey;

  static final _prefix = RegExp('^cat-');
  static final _hash = RegExp(r'-[0-9a-f]{10}$');
  static final _separators = RegExp('[^a-z0-9]+');

  /// Boshidagi `cat-` va oxiridagi `-<10 hex>` olib tashlanadi, qolgan
  /// harf/raqam bo'lmagan belgilar (`-`, `'`) — `_`:
  /// `cat-bank-kredit-va-sug'urta-fd4e0e04dd` → `bank_kredit_va_sug_urta`,
  /// `uy-joy-va-kochmas-mulk` → `uy_joy_va_kochmas_mulk`. Admin xeshni
  /// almashtirsa ham kalit o'zgarmaydi.
  static String keyOf(String slug) {
    final s = slug.trim().toLowerCase().replaceFirst(_prefix, '').replaceFirst(_hash, '');
    final out = s.replaceAll(_separators, '_');
    var start = 0;
    var end = out.length;
    while (start < end && out[start] == '_') {
      start++;
    }
    while (end > start && out[end - 1] == '_') {
      end--;
    }
    return out.substring(start, end);
  }

  factory ServiceCategory.fromJson(Map<String, dynamic> j) {
    final count = j['services_count'] ?? j['servicesCount'];
    final slug = str(j['slug']).trim();
    final title = str(j['title'] ?? j['name']).trim();
    return ServiceCategory(
      id: str(j['id'] ?? j['category_id']).trim(),
      slug: slug,
      title: title,
      description: str(j['description']).trim(),
      parentId: str(j['parent_id'] ?? j['parentId']).trim(),
      sortOrder: numOf(j['sort_order'] ?? j['sortOrder']),
      isActive: _activeOf(j['is_active'] ?? j['active'] ?? j['isActive']),
      servicesCount: count == null ? null : intOrNull(count),
      discoveryTerms: strList(j['discovery_terms'] ?? j['discoveryTerms']),
      titleI18n: _i18n(j['title_i18n']),
      descriptionI18n: _i18n(j['description_i18n']),
      servicesUrl: catalogPath(str(j['services_url'])),
    );
  }

  static Map<String, String> _i18n(Object? v) => {
    for (final e in dict(v).entries)
      if (e.value is String && (e.value as String).trim().isNotEmpty) e.key: (e.value as String).trim(),
  };

  static bool _activeOf(Object? v) {
    if (v is bool) return v;
    if (v is num) return v != 0;
    if (v is String) return !RegExp(r'^(false|0|no|off|inactive)$', caseSensitive: false).hasMatch(v.trim());
    return true;
  }

  /// Javobdagi hamma kategoriya (ID bo'yicha takrorlarsiz, backend tartibida).
  static List<ServiceCategory> listFromJson(Object? body) {
    final seen = <String>{};
    return [
      for (final x in listFrom(body, const ['categories', 'items', 'data']))
        if (x is Map)
          if (ServiceCategory.fromJson(dict(x)) case final c when c.id.isNotEmpty && seen.add(c.id)) c,
    ];
  }

  /// Sahifada ko'rsatiladiganlari: faol, nomi bor, xizmati bor (backend
  /// sanamagan bo'lsa ham ko'rsatiladi) va yuqori darajadagi — `sort_order`
  /// bo'yicha (teng bo'lsa backend tartibida).
  static List<ServiceCategory> visible(List<ServiceCategory> all) {
    final ids = {for (final c in all) c.id};
    return stableSorted(
      all.where(
        (c) =>
            c.isActive &&
            c.title.isNotEmpty &&
            (c.servicesCount == null || c.servicesCount! > 0) &&
            (c.parentId.isEmpty || c.parentId == c.id || !ids.contains(c.parentId)),
      ),
      (a, b) => a.sortOrder.compareTo(b.sortOrder),
    );
  }
}
