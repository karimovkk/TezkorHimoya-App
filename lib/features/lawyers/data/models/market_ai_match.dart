import 'package:tezkor_himoya_app/core/network/json_read.dart';

import 'package:tezkor_himoya_app/features/lawyers/data/models/market_seller.dart';

/// AI qidiruvining bitta mosligi.
///
/// - `userId`: `user_id ?? lawyer_user_id ?? seller_user_id ?? lawyer_id ?? id`.
/// - `score`: `match_score ?? score ?? relevance ?? confidence`; 1 dan katta
///   bo'lsa 100 ga bo'linadi, 0..1 oralig'ida.
/// - `name`/`lawyer_name` bo'lsa — to'liq sotuvchi yozuvi ([seller]).
///
/// Web: `marketplace.ts` → `normAiMatch`.
class MarketAiMatch {
  const MarketAiMatch({required this.userId, required this.score, required this.reasons, required this.seller});

  final String userId;

  /// 0..1.
  final double score;
  final List<String> reasons;
  final MarketSeller? seller;

  factory MarketAiMatch.fromJson(Map<String, dynamic> j) {
    final raw = numOf(j['match_score'] ?? j['score'] ?? j['relevance'] ?? j['confidence'], 0).toDouble();
    final reasons = <String>{
      ...strList(j['match_reasons']),
      str(j['reason'] ?? j['explanation'] ?? j['why'] ?? j['match_reason']).trim(),
    }..remove('');
    final scaled = raw > 1 ? raw / 100 : raw;
    return MarketAiMatch(
      userId: str(j['user_id'] ?? j['lawyer_user_id'] ?? j['seller_user_id'] ?? j['lawyer_id'] ?? j['id']),
      score: scaled.clamp(0, 1).toDouble(),
      reasons: reasons.toList(),
      seller: str(j['name'] ?? j['lawyer_name']).trim().isNotEmpty ? MarketSeller.fromJson(j) : null,
    );
  }
}
