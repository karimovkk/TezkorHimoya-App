import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/network/json_read.dart';
import 'package:tezkor_himoya_app/features/legal/data/legal_api.dart';
import 'package:tezkor_himoya_app/features/legal/data/models/consent_accept_result.dart';
import 'package:tezkor_himoya_app/features/legal/data/models/consent_doc.dart';
import 'package:tezkor_himoya_app/features/legal/data/models/my_consent_row.dart';

/// Huquqiy hujjatlar: JSON → model.
///
/// Til: `ru` → `ru`, `en` → `en`, boshqasi → `uz`. Backend tilni rad etsa
/// (422 `legal_language_not_supported`) bir marta `uz` bilan qayta so'raladi.
class LegalRepository {
  const LegalRepository(this._api);

  final LegalApi _api;

  static const languageRefused = 'legal_language_not_supported';
  static const _listKeys = ['items', 'data', 'consents', 'documents', 'results'];

  /// Backend tushunadigan til kodi.
  static String legalLang(String locale) {
    final l = locale.trim().toLowerCase();
    if (l.startsWith('ru')) return 'ru';
    if (l.startsWith('en')) return 'en';
    return 'uz';
  }

  /// Hamma faol va eski versiyalar (filtrlanmagan). Joriylarini `currentConsents` tanlaydi.
  Future<List<ConsentDoc>> listDocs(String lang) async {
    final l = legalLang(lang);
    final body = await _get(l, (x) => _api.listConsents(x));
    return [
      for (final m in listFrom(body, _listKeys).whereType<Map>())
        ConsentDoc.fromJson(dict(m), lang: l),
    ].where((d) => d.id.isNotEmpty && d.slug.isNotEmpty).toList();
  }

  Future<ConsentDoc> getDoc(String id, String lang) async {
    final l = legalLang(lang);
    return ConsentDoc.fromJson(dict(await _get(l, (x) => _api.getConsent(id, x))), lang: l);
  }

  Future<ConsentDoc> getDocBySlug(String slug, String lang) async {
    final l = legalLang(lang);
    return ConsentDoc.fromJson(dict(await _get(l, (x) => _api.getConsentBySlug(slug, x))), lang: l);
  }

  /// Foydalanuvchining qabul qilish holati (ID'siz qatorlar tashlanadi).
  Future<List<MyConsentRow>> myConsents(String lang) async {
    final l = legalLang(lang);
    final body = await _get(l, (x) => _api.myConsents(x));
    return [
      for (final m in listFrom(body, _listKeys).whereType<Map>())
        MyConsentRow.fromJson(dict(m), lang: l),
    ].where((r) => r.id.isNotEmpty).toList();
  }

  /// Qabul qilishni yozadi. Hech qachon xato tashlamaydi.
  Future<ConsentAcceptResult> accept(String id, String version) async {
    try {
      await _api.accept(id, version);
      return const ConsentAcceptResult(ConsentAcceptOutcome.synced, 200);
    } on ApiError catch (e) {
      return ConsentAcceptResult.fromError(e.status, e.message ?? '');
    } catch (_) {
      // Kutilmagan xato: keyinroq qayta urinamiz.
      return const ConsentAcceptResult(ConsentAcceptOutcome.retry, 0);
    }
  }

  Future<dynamic> _get(String lang, Future<dynamic> Function(String lang) request) async {
    try {
      return await request(lang);
    } on ApiError catch (e) {
      if (lang != 'uz' && e.status == 422 && e.errorCode == languageRefused) return request('uz');
      rethrow;
    }
  }
}

final legalRepositoryProvider =
    Provider<LegalRepository>((ref) => LegalRepository(ref.watch(legalApiProvider)));
