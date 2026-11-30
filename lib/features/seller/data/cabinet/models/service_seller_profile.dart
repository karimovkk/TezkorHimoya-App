import 'package:tezkor_himoya_app/core/network/json_read.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/cabinet_json.dart';

/// `manage` javobidagi `profile` — xizmatlar ko'rinishi uchun tasdiq holati
/// (web `normProfile`).
class ServiceSellerProfile {
  const ServiceSellerProfile({
    required this.userId,
    required this.sellerType,
    required this.isVerified,
    required this.verificationStatus,
  });

  final String userId;
  final String sellerType;
  final bool isVerified;

  /// Kichik harflarda.
  final String verificationStatus;

  factory ServiceSellerProfile.fromJson(Object? raw) {
    final d = dict(raw);
    final badge = dict(d['verification_badge']);
    final verification = dict(d['verification']);
    final status = str(firstNonNull([d['verification_status'], verification['status'], badge['status'], d['status']]))
        .trim()
        .toLowerCase();
    final statusVerified = status == 'approved' || status == 'verified';
    return ServiceSellerProfile(
      userId: str(d['user_id']),
      sellerType: str(d['seller_type']),
      isVerified:
          d['is_verified'] == true ||
          d['lexgo_verified'] == true ||
          d['verified'] == true ||
          badge['visible'] == true ||
          statusVerified,
      verificationStatus: status,
    );
  }

  /// Marketplace uchun tasdiqlangan.
  bool get verified => isVerified && (verificationStatus == 'approved' || verificationStatus == 'verified');
}
