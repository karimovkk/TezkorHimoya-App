import 'package:tezkor_himoya_app/core/network/json_read.dart';

/// Shablonlar katalogi yo'nalishi: `GET /document-template-categories`.
///
/// Web: `getDocumentTemplateCategories` (`law/lib/services/backend.ts`).
class DocTemplateCategory {
  const DocTemplateCategory({
    required this.key,
    required this.title,
    required this.templatesCount,
    required this.languages,
    required this.listUrl,
  });

  /// `legal-doc-civil`, `legal-doc-criminal`, ...
  final String key;
  final String title;
  final int templatesCount;

  /// `uz-latn`, `uz-cyrl`, `ru`, `en`.
  final List<String> languages;
  final String listUrl;

  factory DocTemplateCategory.fromJson(Map<String, dynamic> j) => DocTemplateCategory(
        key: str(pick(j, const ['key', 'slug'])),
        title: str(pick(j, const ['title', 'name'])),
        templatesCount: intOf(j['templates_count']),
        languages: strList(j['languages']),
        listUrl: str(j['list_url']),
      );

  /// Javob massiv yoki `categories` / `items` / `data` ichida keladi;
  /// kalitsiz yozuvlar tashlanadi.
  static List<DocTemplateCategory> listFromJson(Object? body) =>
      mapList(listFrom(body, const ['categories', 'items', 'data']), DocTemplateCategory.fromJson)
          .where((c) => c.key.isNotEmpty)
          .toList();
}
