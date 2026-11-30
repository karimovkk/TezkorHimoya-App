import 'package:tezkor_himoya_app/core/network/json_read.dart';

/// AI javobidagi manba (odatda lex.uz moddasi).
///
/// Backend manbani matn (= sarlavha) yoki
/// `{title | name | document | source, url, snippet}` ko'rinishida yuboradi.
/// Kalitlar JS `??` kabi o'qiladi (bo'sh matn ham qiymat).
/// Web manbasi: `law/lib/api.ts` (`normSources`).
class AiSource {
  const AiSource({required this.title, this.url, this.snippet});

  /// Masalan: "Mehnat kodeksi, 161-modda. Ishdan bo'shatish".
  final String title;

  /// Faqat matn bo'lsa o'qiladi. Ochishdan oldin sxema tekshiriladi.
  final String? url;

  /// Moddadan iqtibos.
  final String? snippet;

  factory AiSource.fromJson(Object? v) {
    if (v is String) return AiSource(title: v);
    final d = dict(v);
    return AiSource(
      title: str(pickDefined(d, const ['title', 'name', 'document', 'source'])),
      url: d['url'] is String ? d['url'] as String : null,
      snippet: d['snippet'] is String ? d['snippet'] as String : null,
    );
  }

  /// Ro'yxat bo'lmasa bo'sh ro'yxat. Har bir element (matn yoki obyekt) o'qiladi.
  static List<AiSource> listFrom(Object? v) =>
      v is List ? v.map(AiSource.fromJson).toList() : const <AiSource>[];
}
