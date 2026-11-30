import 'package:flutter/foundation.dart' show immutable;

import 'package:tezkor_himoya_app/core/network/json_read.dart';

/// Shablonlar yo'nalishi: `GET /document-template-categories` (ochiq yo'l).
///
/// Web: `getDocumentTemplateCategories` (`law/lib/services/backend.ts`).
@immutable
class TemplateCategory {
  const TemplateCategory({required this.key, this.title = '', this.templatesCount = 0, this.languages = const []});

  /// `legal-doc-civil` …
  final String key;

  /// Backend nomi (tarjimasi bo'lmagan kalitlar uchun).
  final String title;
  final int templatesCount;
  final List<String> languages;

  factory TemplateCategory.fromJson(Map<String, dynamic> j) => TemplateCategory(
    key: str(pick(j, const ['key', 'slug'])).trim(),
    title: str(pick(j, const ['title', 'name'])).trim(),
    templatesCount: intOf(j['templates_count']),
    languages: strList(j['languages']),
  );

  /// Ro'yxat javobi (`categories`, `items`, `data` yoki to'g'ridan-to'g'ri); kalitsizlar tashlanadi.
  static List<TemplateCategory> listFromBody(Object? body) => [
    for (final m in listFrom(body, const ['categories', 'items', 'data']).whereType<Map>())
      TemplateCategory.fromJson(dict(m)),
  ]..removeWhere((c) => c.key.isEmpty);
}
