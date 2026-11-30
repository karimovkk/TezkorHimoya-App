import 'package:tezkor_himoya_app/core/network/json_read.dart';
import 'package:tezkor_himoya_app/features/legal/data/models/consent_doc.dart';

/// `GET /legal/consents/me` qatori: foydalanuvchi qaysi hujjatning qaysi
/// versiyasini qabul qilgan. Qator tekis yoki maydonlari `consent` ichida
/// keladi (matnsiz, faqat qisqa ma'lumot).
///
/// Web manbasi: `listMyConsentRows` (`law/lib/services/backend.ts`).
class MyConsentRow {
  const MyConsentRow({
    required this.id,
    required this.slug,
    required this.version,
    required this.title,
    required this.accepted,
    required this.requiresReaccept,
    required this.acceptedAt,
    required this.detailUrl,
  });

  final String id;
  final String slug;
  final String version;
  final String title;

  /// Maydon bo'lmasa — qabul qilingan deb hisoblanadi.
  final bool accepted;

  /// Yangi versiya chiqqan: qayta qabul qilish kerak.
  final bool requiresReaccept;
  final DateTime? acceptedAt;

  /// To'liq matn manzili (standart: `/legal/consents/{id}`).
  final String detailUrl;

  /// Qabul qilingan va qayta qabul qilish talab qilinmaydi.
  bool get isCurrent => accepted && !requiresReaccept;

  factory MyConsentRow.fromJson(Map<String, dynamic> d, {String lang = 'uz'}) {
    final c = dict(d['consent']);
    // Tekis maydon bo'lsa (null bo'lsa ham) o'sha olinadi, bo'lmasa `consent` ichidagisi.
    Object? field(String k) => d.containsKey(k) ? d[k] : c[k];
    final id = str(field('consent_id') ?? field('id')).trim();
    final doc = ConsentDoc.fromJson({...c, ...d, 'id': id}, lang: lang);
    final accepted = field('accepted');
    final detail = str(field('detail_url')).trim();
    return MyConsentRow(
      id: id,
      slug: str(field('slug')).trim().toLowerCase(),
      version: str(field('version')).trim(),
      title: doc.title,
      accepted: accepted == null || boolOf(accepted, true),
      requiresReaccept: boolOf(field('requires_reaccept')),
      acceptedAt: dateOf(field('accepted_at')),
      detailUrl: detail.isNotEmpty ? detail : (id.isNotEmpty ? '/legal/consents/$id' : ''),
    );
  }
}
