import 'package:tezkor_himoya_app/core/network/api_client.dart';

/// Huquqiy hujjatlar API'si (faqat HTTP, JSON o'qilmaydi). Ilova faqat
/// ko'radi: katalog, shablon namunasi, mavjud so'rovlar, tayyor fayl va chat.
///
/// Web: `law/lib/services/docTemplates.ts` va `law/lib/services/backend.ts`
/// (hujjat so'rovlari bo'limi). `docs/web_contract_report.md` → docs_orders.
class DocumentsApi {
  const DocumentsApi(this._api);

  final ApiClient _api;

  static String _enc(String id) => Uri.encodeComponent(id);

  // ── Katalog va shablonlar ─────────────────────────────────────────

  Future<dynamic> categories() => _api.get('/document-template-categories');

  Future<dynamic> catalog({
    required int limit,
    required int offset,
    String? category,
    String? language,
    String? query,
  }) => _api.get(
    '/document-templates-catalog',
    query: {'limit': limit, 'offset': offset, 'category': category, 'language': language, 'q': query?.trim()},
  );

  Future<dynamic> template(String id) => _api.get('/document-templates/${_enc(id)}');

  /// Backend chizgan shablon matni (bo'sh javoblar bilan).
  Future<dynamic> renderTemplate(String id) =>
      _api.post('/document-templates/${_enc(id)}/render', body: {'answers': <String, String>{}});

  /// Maydon belgilarisiz asl DOCX (Bearer) — faqat ko'ruvchida chizish uchun.
  /// Hisobga ochiq bo'lmasa — 402/403.
  Future<DownloadedFile> cleanSourceFile(String id) =>
      _api.download('/document-templates/${_enc(id)}/clean-source-file');

  // ── Hujjat so'rovlari (faqat o'qish) ──────────────────────────────

  Future<dynamic> request(String id) => _api.get('/document-requests/${_enc(id)}');

  /// Tayyor fayl (PDF yoki DOCX). 409 — hali yaratilmagan.
  Future<DownloadedFile> file(String id) => _api.download('/document-requests/${_enc(id)}/file');

  Future<dynamic> chat(String id) => _api.get('/document-requests/${_enc(id)}/chat');

  Future<dynamic> serviceFlow({String? mode, String? status, required int limit, required int offset}) => _api.get(
    '/document-requests/service-flow',
    query: {'mode': mode, 'status': status, 'limit': limit, 'offset': offset},
  );
}
