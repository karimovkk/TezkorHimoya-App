import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/network/api_client.dart';
import 'package:tezkor_himoya_app/core/providers.dart';

/// Huquqiy hujjatlar HTTP so'rovlari. Hamma GET'larga `lang` beriladi.
///
/// Web manbasi: `legalGet`, `listLegalConsents`, `getLegalConsent`,
/// `getLegalConsentBySlug`, `listMyConsentRows`, `acceptLegalConsent`.
class LegalApi {
  const LegalApi(this._client);

  final ApiClient _client;

  /// Joriy hujjatlar ro'yxati (ochiq, matnsiz qisqa ko'rinish).
  Future<dynamic> listConsents(String lang) => _client.get('/legal/consents', query: {'lang': lang});

  /// Bitta hujjat to'liq matni bilan.
  Future<dynamic> getConsent(String id, String lang) =>
      _client.get('/legal/consents/${Uri.encodeComponent(id)}', query: {'lang': lang});

  /// Kanonik slug yoki taxallus (`terms` → `user_offer`) bo'yicha.
  Future<dynamic> getConsentBySlug(String slug, String lang) =>
      _client.get('/legal/consents/by-slug/${Uri.encodeComponent(slug)}', query: {'lang': lang});

  /// Foydalanuvchining qabul qilganlari (Bearer).
  Future<dynamic> myConsents(String lang) => _client.get('/legal/consents/me', query: {'lang': lang});

  /// Qabul qilishni yozish (Bearer). Versiya noma'lum bo'lsa `{}`.
  Future<dynamic> accept(String id, String version) => _client.post(
        '/legal/consents/${Uri.encodeComponent(id)}/accept',
        body: version.isNotEmpty ? {'version': version} : <String, dynamic>{},
      );
}

final legalApiProvider = Provider<LegalApi>((ref) => LegalApi(ref.watch(apiClientProvider)));
