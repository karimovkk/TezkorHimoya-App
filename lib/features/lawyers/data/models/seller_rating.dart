import 'package:tezkor_himoya_app/core/network/json_read.dart';

import 'package:tezkor_himoya_app/features/lawyers/data/models/market_json.dart';

/// Reyting omili: kalit va 0..100 ball.
typedef RatingComponent = ({String key, num score});

/// Sotuvchi reytingining tarkibi (`GET /marketplace/lawyers/{id}/rating`).
/// Formula backendda; bu yerda hech narsa hisoblanmaydi. Xato bo'lsa bo'lim
/// ko'rsatilmaydi.
///
/// Web: `law/lib/services/sellerRating.ts` → `sellerRatingOf`.
class SellerRating {
  const SellerRating({
    required this.rated,
    required this.publicRating,
    required this.rankingScore,
    required this.reviews,
    required this.unratedText,
    required this.components,
    required this.completed,
    required this.terminal,
    required this.responseSeconds,
    required this.experienceYears,
    required this.calculatedAt,
  });

  final bool rated;
  final num? publicRating;
  final num? rankingScore;
  final num reviews;

  /// Backendning "baholanmagan" matni ('' — standart matn).
  final String unratedText;
  final List<RatingComponent> components;
  final num completed;
  final num terminal;
  final num? responseSeconds;
  final num? experienceYears;
  final DateTime? calculatedAt;

  static const componentOrder = [
    'client_reviews',
    'completion_rate',
    'acceptance_rate',
    'response_score',
    'verified_experience',
    'verified_achievements',
  ];

  factory SellerRating.fromJson(Map<String, dynamic> j) {
    final c = dict(j['components']);
    final m = dict(j['metrics']);
    final keys = [
      ...componentOrder.where(c.containsKey),
      ...c.keys.where((k) => !componentOrder.contains(k)),
    ];
    final status = str(j['rating_status']).toLowerCase();
    return SellerRating(
      rated: status.isNotEmpty ? status != 'unrated' : numOf(j['reviews_count']) > 0,
      publicRating: jsNumber(j['public_rating']),
      rankingScore: jsNumber(j['ranking_score']),
      reviews: numOf(j['reviews_count']),
      unratedText: str(j['unrated_display']),
      components: [for (final k in keys) (key: k, score: numOf(c[k]).clamp(0, 100))],
      completed: numOf(m['completed_orders']),
      terminal: numOf(m['terminal_orders']),
      responseSeconds: jsNumber(m['average_response_seconds']),
      experienceYears: jsNumber(m['verified_experience_years']),
      calculatedAt: dateOf(j['calculated_at']),
    );
  }
}
