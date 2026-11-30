import 'package:tezkor_himoya_app/core/network/json_read.dart';

/// Profil sharhi (`GET /marketplace/lawyers/{id}` → `reviews[]`).
///
/// Web: `marketplace.ts` → `normReview`. Baho 0 va izoh bo'sh bo'lsa
/// sharh ko'rsatilmaydi ([isShown]).
class MarketReview {
  const MarketReview({
    required this.id,
    required this.rating,
    required this.comment,
    required this.author,
    required this.createdAt,
    required this.reply,
  });

  final String id;
  final num rating;
  final String comment;

  /// Muallif ismi ('' — "Mijoz" deb ko'rsatiladi).
  final String author;
  final DateTime? createdAt;
  final String reply;

  bool get isShown => rating > 0 || comment.isNotEmpty;

  factory MarketReview.fromJson(Map<String, dynamic> j) {
    final p = dict(j['payload']);
    final author = dict(j['author'] ?? j['client'] ?? j['reviewer']);
    return MarketReview(
      id: str(j['id']),
      rating: numOf(j['rating'] ?? p['rating']),
      comment: str(j['comment'] ?? p['comment']).trim(),
      author: str(j['author_name'] ?? j['client_name'] ?? j['reviewer_name'] ?? author['name'] ?? p['client_name']).trim(),
      createdAt: dateOf(j['created_at'] ?? p['rated_at']),
      reply: str(j['reply'] ?? j['seller_reply'] ?? p['reply']).trim(),
    );
  }
}
