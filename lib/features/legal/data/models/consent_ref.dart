import 'package:tezkor_himoya_app/core/network/json_read.dart';

/// Qabul qilingan hujjatga havola: ID, slug va versiya (bo'sh bo'lishi mumkin).
///
/// Manbalar: `/legal/consents/me` qatorlari, `/auth/me` dagi
/// `accepted_consents | user_consents | consents` (kelajak uchun, hozir
/// kelmaydi) va qurilmadagi yuborilmagan roziliklar navbati.
///
/// Web manbasi: `acceptedConsentsOf` (`law/lib/services/backend.ts`).
class ConsentRef {
  const ConsentRef({required this.id, this.slug = '', this.version = ''});

  final String id;
  final String slug;
  final String version;

  /// Ro'yxat elementi: ID matni/raqami yoki `{consent_id|consent_document_id|document_id|id, slug, version}`.
  static ConsentRef? fromJson(Object? v) {
    if (v is String || v is num) {
      final id = str(v).trim();
      return id.isEmpty ? null : ConsentRef(id: id);
    }
    if (v is! Map) return null;
    final c = dict(v);
    final id = str(pick(c, const ['consent_id', 'consent_document_id', 'document_id', 'id'])).trim();
    if (id.isEmpty) return null;
    return ConsentRef(
      id: id,
      slug: str(c['slug']).trim().toLowerCase(),
      version: str(c['version']).trim(),
    );
  }

  /// `/auth/me` foydalanuvchisidagi qabul qilingan hujjatlar (bo'lmasa — bo'sh).
  static List<ConsentRef> listFromUser(Map<String, dynamic> user) {
    final raw = pick(user, const ['accepted_consents', 'user_consents', 'consents']);
    return [for (final x in listOf(raw)) ?ConsentRef.fromJson(x)];
  }
}
