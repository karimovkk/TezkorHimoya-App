/// Sotuvchining ommaviy ishonch belgilari: tasdiqlanganmi va reyting
/// ko'rsatiladimi.
///
/// Qoidalar (web `law/lib/services/trust.ts` → `sellerTrustOf`, hisobot lawyers-1):
/// - `verification_badge` obyekt bo'lsa: `verified = badge.visible == true`.
/// - Aks holda `lexgo_verified ?? is_verified ?? verified` dan BIRINCHI null
///   bo'lmagani `== true` (OR emas). `{lexgo_verified:false, is_verified:true}`
///   tasdiqlanmagan.
/// - Reyting: `rating_status` bo'lsa `rated && rating > 0`; bo'lmasa
///   `reviews_count >= 5 && rating > 0`.
class SellerTrust {
  const SellerTrust({
    required this.rated,
    required this.ratingStatus,
    required this.ratingLabel,
    required this.verified,
    required this.badgeLabel,
  });

  final bool rated;

  /// `rated` | `unrated` | ''.
  final String ratingStatus;
  final String ratingLabel;
  final bool verified;

  /// `verification_badge.label` (bo'sh bo'lsa standart "Tasdiqlangan" matni).
  final String badgeLabel;

  factory SellerTrust.of(Map<String, dynamic> j, {required num rating, required num reviews}) {
    final rs = j['rating_status'];
    final status = rs == 'rated' || rs == 'unrated' ? rs as String : '';
    final b = j['verification_badge'];
    final badge = b is Map ? b : null;
    final legacy = j['lexgo_verified'] ?? j['is_verified'] ?? j['verified'];
    final label = j['rating_label'];
    final badgeText = badge?['label'];
    return SellerTrust(
      rated: status.isNotEmpty ? status == 'rated' && rating > 0 : reviews >= 5 && rating > 0,
      ratingStatus: status,
      ratingLabel: label is String ? label.trim() : '',
      verified: badge != null ? badge['visible'] == true : legacy == true,
      badgeLabel: badgeText is String ? badgeText.trim() : '',
    );
  }
}
