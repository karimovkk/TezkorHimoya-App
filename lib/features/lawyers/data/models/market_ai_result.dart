import 'package:tezkor_himoya_app/core/network/json_read.dart';

import 'package:tezkor_himoya_app/features/lawyers/data/models/market_ai_match.dart';
import 'package:tezkor_himoya_app/features/lawyers/data/models/meta_service.dart';

/// `POST /marketplace/ai-search` javobi.
///
/// Mosliklar `items`, keyin `matches`, `results`, `lawyers` dan olinadi.
/// To'liq sotuvchi yozuvi kelgan, lekin tasdiqlanmagan moslik TASHLANADI
/// (AI yo'li orqali tasdiqlanmagan sotuvchi ommaviy ro'yxatga kirmaydi).
/// Takroriy `userId` lar olib tashlanadi.
///
/// Web: `marketplace.ts` → `aiSearchMarketplace`.
class MarketAiResult {
  const MarketAiResult({
    required this.query,
    required this.matches,
    required this.summary,
    required this.disclaimer,
    required this.total,
    required this.hasMore,
    required this.suggestedServices,
  });

  /// Qaysi so'rov uchun (ekranda joriy so'rov bilan solishtiriladi).
  final String query;
  final List<MarketAiMatch> matches;
  final String summary;

  /// Backend ogohlantirishi (faqat o'zbekcha keladi).
  final String disclaimer;
  final num total;
  final bool hasMore;
  final List<MetaService> suggestedServices;

  factory MarketAiResult.fromJson(Object? body, {required String query}) {
    final j = dict(body);
    final meta = dict(j['meta']);
    final list = listOf(j['items'] ?? j['matches'] ?? j['results'] ?? j['lawyers']);
    final seen = <String>{};
    final matches = mapList(list, MarketAiMatch.fromJson)
        .where((m) => m.userId.isNotEmpty && (m.seller == null || m.seller!.verified) && seen.add(m.userId))
        .toList();
    return MarketAiResult(
      query: query,
      matches: matches,
      summary: str(j['summary'] ?? j['explanation'] ?? j['message']),
      disclaimer: str(j['disclaimer']).trim(),
      total: numOf(j['total'], matches.length),
      hasMore: j['has_more'] == true,
      suggestedServices: mapList(j['suggested_services'] ?? meta['suggested_services'], MetaService.fromSuggested)
          .where((s) => s.id.isNotEmpty)
          .toList(),
    );
  }
}
