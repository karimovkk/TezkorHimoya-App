import 'package:tezkor_himoya_app/core/network/json_read.dart';

/// Kabinet javobidagi `profile` (sotuvchining o'z profili, qisqa).
class CabinetProfile {
  const CabinetProfile({
    required this.name,
    required this.region,
    required this.sellerType,
    required this.verificationStatus,
    required this.licenseNumber,
    required this.reviews,
    required this.rating,
    required this.totalCases,
  });

  final String name;
  final String region;
  final String sellerType;
  final String verificationStatus;
  final String licenseNumber;

  /// Baholar soni (`reviews_count` yoki `reviews`).
  final int reviews;
  final num rating;
  final int totalCases;

  factory CabinetProfile.fromJson(Map<String, dynamic> j) {
    final user = dict(j['user']);
    return CabinetProfile(
      name: str(pick(j, const ['lawyer_name', 'name']) ?? pick(user, const ['name']) ?? j['full_name']).trim(),
      region: str(j['region']).trim(),
      sellerType: str(j['seller_type']).trim(),
      verificationStatus: str(j['verification_status']).trim(),
      licenseNumber: str(j['license_number']).trim(),
      reviews: intOf(pick(j, const ['reviews_count', 'reviews'])),
      rating: numOf(j['rating']),
      totalCases: intOf(j['total_cases']),
    );
  }
}
