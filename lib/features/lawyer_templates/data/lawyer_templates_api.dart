import 'package:tezkor_himoya_app/core/network/api_client.dart';

/// Yurist uchun hujjat shablonlari kutubxonasi.
///
/// Web: `components/portal/docCatalog/LawyerTemplates.tsx`,
/// `law/lib/services/docTemplates.ts` (`listTemplateCatalog`),
/// `law/lib/services/backend.ts` (`getDocumentTemplateCategories`, `downloadTemplateFile`).
class LawyerTemplatesApi {
  const LawyerTemplatesApi(this._api);

  final ApiClient _api;

  /// Bir sahifadagi kartalar soni (web `CATALOG_PAGE`).
  static const pageSize = 48;

  /// Yo'nalishlar va ulardagi shablonlar soni.
  Future<dynamic> categories() => _api.get('/document-template-categories');

  /// Katalog sahifasi: backend o'zi qidiradi va sahifalaydi.
  Future<dynamic> catalog({String category = '', String query = '', int offset = 0}) => _api.get(
    '/document-templates-catalog',
    query: {'limit': '$pageSize', 'offset': '$offset', 'category': category, 'q': query.trim()},
  );

  /// Shablonning asl fayli (DOCX) — Bearer bilan.
  Future<DownloadedFile> file(String id) => _api.download('/document-templates/${Uri.encodeComponent(id)}/file');
}
