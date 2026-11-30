import 'package:tezkor_himoya_app/core/network/json_read.dart';

import 'package:tezkor_himoya_app/features/lawyers/data/models/market_category.dart';
import 'package:tezkor_himoya_app/features/lawyers/data/models/market_json.dart';
import 'package:tezkor_himoya_app/features/lawyers/data/models/market_service.dart';
import 'package:tezkor_himoya_app/features/lawyers/data/models/seller_trust.dart';

/// Sotuvchining OMMAVIY ko'rinishi (`GET /marketplace/lawyers` elementi va
/// `GET /marketplace/lawyers/{id}`).
///
/// Litsenziya raqami, ma'lumoti va tekshiruv holati bu yerda YO'Q — ular
/// faqat egasi va tekshiruvchilar uchun. Ommaviy belgi faqat [verified] va
/// [badgeLabel]. Rasm maydoni yo'q (bosh harflar ko'rsatiladi).
///
/// Web: `law/lib/services/marketplace.ts` → `normMarketSeller`.
class MarketSeller {
  const MarketSeller({
    required this.id,
    required this.userId,
    required this.publicId,
    required this.name,
    required this.sellerType,
    required this.verified,
    required this.badgeLabel,
    required this.rated,
    required this.ratingStatus,
    required this.ratingLabel,
    required this.region,
    required this.district,
    required this.specializations,
    required this.languages,
    required this.bio,
    required this.experienceYears,
    required this.priorYears,
    required this.totalCases,
    required this.winsCount,
    required this.partialWins,
    required this.successRate,
    required this.rating,
    required this.reviewsCount,
    required this.servicesCount,
    required this.serviceTitles,
    required this.categories,
    required this.completedOrders,
    required this.responseRate,
    required this.trustScore,
    required this.onlineNow,
    required this.available,
    required this.services,
    required this.barAssociation,
    required this.organizationName,
    required this.createdAt,
  });

  final String id;

  /// Sotuvchining foydalanuvchi ID'si: profil yo'li va chat uchun.
  final String userId;
  final String publicId;
  final String name;

  /// `advokat` | `yurist` | `advokat_tashkiloti` (kichik harfda).
  final String sellerType;
  final bool verified;
  final String badgeLabel;
  final bool rated;
  final String ratingStatus;
  final String ratingLabel;
  final String region;
  final String district;
  final List<String> specializations;
  final List<String> languages;
  final String bio;

  /// Advokat uchun tasdiqlangan guvohnoma yillari, bo'lmasa umumiy tajriba.
  final num experienceYears;

  /// Advokatning oldingi (yuristlik) yillari.
  final num priorYears;
  final num totalCases;
  final num winsCount;
  final num partialWins;
  final num successRate;
  final num rating;
  final num reviewsCount;
  final num servicesCount;
  final List<String> serviceTitles;
  final List<MarketCategory> categories;
  final num completedOrders;
  final num responseRate;
  final num trustScore;
  final bool onlineNow;

  /// `availability.status != 'offline'`.
  final bool available;
  final List<MarketService> services;
  final String barAssociation;
  final String organizationName;
  final DateTime? createdAt;

  /// Muvaffaqiyat foizi faqat 5 va undan ko'p ishda ko'rsatiladi.
  bool get hasSuccess => totalCases >= 5;

  factory MarketSeller.fromJson(Map<String, dynamic> j) {
    final avail = dict(j['availability']);
    final services = mapList(j['services'], MarketService.fromJson).where((s) => s.id.isNotEmpty).toList();
    final expYears = numOf(j['experience_years']);
    final exp = verifiedAdvocateYears(j) ?? orNum(expYears, numOf(j['lawyer_experience_years']));
    final rating = numOf(j['rating']);
    final reviews = numOf(j['reviews_count']);
    final trust = SellerTrust.of(j, rating: rating, reviews: reviews);
    return MarketSeller(
      id: str(j['id']),
      userId: str(j['user_id'] ?? j['id']),
      publicId: str(j['public_id']),
      name: str(j['lawyer_name'] ?? j['name']).trim(),
      sellerType: str(j['seller_type']).toLowerCase(),
      verified: trust.verified,
      badgeLabel: trust.badgeLabel,
      rated: trust.rated,
      ratingStatus: trust.ratingStatus,
      ratingLabel: trust.ratingLabel,
      region: str(j['region']).trim(),
      district: str(j['district']).trim(),
      specializations: strList(j['specializations']),
      languages: strList(j['languages']),
      bio: str(j['bio']).trim(),
      experienceYears: exp,
      priorYears: expYears != 0 ? numOf(j['lawyer_experience_years']) : 0,
      totalCases: numOf(j['total_cases']),
      winsCount: numOf(j['wins_count']),
      partialWins: numOf(j['partial_wins_count']),
      successRate: numOf(j['success_rate']),
      rating: rating,
      reviewsCount: reviews,
      servicesCount: numOf(j['services_count'], services.length),
      serviceTitles: strList(j['service_titles']).map(cleanDocTitle).toList(),
      categories: mapList(
        j['categories'],
        MarketCategory.fromJson,
      ).where((c) => c.id.isNotEmpty || c.title.isNotEmpty).toList(),
      completedOrders: numOf(j['completed_orders']),
      responseRate: numOf(j['response_rate']),
      trustScore: numOf(j['trust_score']),
      onlineNow: j['online_now'] == true,
      available: str(avail['status'], 'available') != 'offline',
      services: services,
      barAssociation: str(j['bar_association']).trim(),
      organizationName: str(j['organization_name']).trim(),
      createdAt: dateOf(j['created_at']),
    );
  }
}
