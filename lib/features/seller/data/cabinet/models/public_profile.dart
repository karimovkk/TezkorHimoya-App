import 'package:tezkor_himoya_app/core/network/json_read.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/cabinet_json.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/own_lawyer_profile.dart';

/// Mijozlar ko'radigan ommaviy profil ("Mijozlar sizni qanday ko'radi"):
/// `GET /marketplace/lawyers/{userId}` dan faqat sahifaga keraklisi.
///
/// O'qish qoidalari mijozning mutaxassis sahifasidagi bilan bir xil (web
/// `normMarketSeller`, `sellerTrustOf`, `verifiedAdvocateYears`):
/// - tasdiqlangan — `verification_badge` obyekt bo'lsa `visible == true`,
///   aks holda `lexgo_verified ?? is_verified ?? verified` dan birinchi null
///   bo'lmagani `== true`;
/// - reyting ko'rsatiladi — `rating_status` bo'lsa `rated` va baho > 0,
///   bo'lmasa kamida 5 ta baho va baho > 0;
/// - tajriba — advokatning tasdiqlangan guvohnoma yillari, bo'lmasa
///   `experience_years || lawyer_experience_years`.
class PublicProfile {
  const PublicProfile({
    required this.name,
    required this.sellerType,
    required this.verified,
    required this.rated,
    required this.rating,
    required this.reviewsCount,
    required this.region,
    required this.district,
    required this.specializations,
    required this.languages,
    required this.bio,
    required this.experienceYears,
    required this.totalCases,
    required this.successRate,
    required this.completedOrders,
    required this.barAssociation,
    required this.organizationName,
    required this.services,
    required this.reviews,
  });

  final String name;

  /// `advokat` | `yurist` | `advokat_tashkiloti` (kichik harfda).
  final String sellerType;
  final bool verified;
  final bool rated;
  final num rating;
  final num reviewsCount;
  final String region;
  final String district;
  final List<String> specializations;
  final List<String> languages;
  final String bio;
  final num experienceYears;
  final num totalCases;
  final num successRate;
  final num completedOrders;
  final String barAssociation;
  final String organizationName;
  final List<PublicService> services;
  final List<PublicReview> reviews;

  /// Muvaffaqiyat foizi faqat kamida 5 ta ishda ko'rsatiladi (mijoz sahifasidagidek).
  bool get hasSuccess => totalCases >= 5;

  bool get advocate => sellerType == 'advokat' || sellerType == 'advokat_tashkiloti';

  factory PublicProfile.fromJson(Map<String, dynamic> j, {List<PublicService>? services}) {
    final rating = numOf(j['rating']);
    final reviews = numOf(j['reviews_count']);
    final status = j['rating_status'];
    final badge = j['verification_badge'];
    final legacy = j['lexgo_verified'] ?? j['is_verified'] ?? j['verified'];
    final years = numOrNull(j['advocate_active_experience_years']);
    final exp = numOf(j['experience_years']);
    return PublicProfile(
      name: str(j['lawyer_name'] ?? j['name']).trim(),
      sellerType: str(j['seller_type']).trim().toLowerCase(),
      verified: badge is Map ? badge['visible'] == true : legacy == true,
      rated: status == 'rated' || status == 'unrated' ? status == 'rated' && rating > 0 : reviews >= 5 && rating > 0,
      rating: rating,
      reviewsCount: reviews,
      region: str(j['region']).trim(),
      district: str(j['district']).trim(),
      specializations: strList(j['specializations']),
      languages: strList(j['languages']),
      bio: str(j['bio']).trim(),
      experienceYears: years ?? (exp != 0 ? exp : numOf(j['lawyer_experience_years'])),
      totalCases: numOf(j['total_cases']),
      successRate: numOf(j['success_rate']),
      completedOrders: numOf(j['completed_orders']),
      barAssociation: str(j['bar_association']).trim(),
      organizationName: str(j['organization_name']).trim(),
      services: services ?? mapList(j['services'], PublicService.fromJson).where((s) => s.id.isNotEmpty).toList(),
      reviews: mapList(j['reviews'], PublicReview.fromJson).where((r) => r.isShown).toList(),
    );
  }

  /// Profil hali ommaviy ro'yxatda yo'q (tasdiqlanmagan): o'z kasbiy
  /// profilidan yasalgan ko'rinish — tasdiq belgisi, baho va xizmatlarsiz.
  factory PublicProfile.fromOwn(OwnLawyerProfile p, {required String name, required bool advocate}) => PublicProfile(
    name: name,
    sellerType: advocate ? 'advokat' : 'yurist',
    verified: false,
    rated: false,
    rating: 0,
    reviewsCount: 0,
    region: p.region,
    district: p.district,
    specializations: p.specializations,
    languages: p.languages,
    bio: p.bio.trim(),
    experienceYears: advocate ? (p.advocateActiveYears ?? 0) : p.experienceYears,
    totalCases: p.totalCases,
    successRate: p.successRate,
    completedOrders: 0,
    barAssociation: p.barAssociation,
    organizationName: p.organizationName,
    services: const [],
    reviews: const [],
  );

  /// "Ko'rish" (saqlanmagan tahrir): tahrir qilinadigan maydonlar [d] dan,
  /// tasdiq belgisi, baho, xizmatlar va sharhlar — shu (joriy) profildan.
  PublicProfile withDraft(PublicProfileDraft d) => PublicProfile(
    name: d.name.trim(),
    sellerType: sellerType.isEmpty || advocate != d.advocate ? (d.advocate ? 'advokat' : 'yurist') : sellerType,
    verified: verified,
    rated: rated,
    rating: rating,
    reviewsCount: reviewsCount,
    region: d.region.trim(),
    district: d.district.trim(),
    specializations: d.specializations,
    languages: d.languages,
    bio: d.bio.trim(),
    experienceYears: d.experienceYears,
    totalCases: d.totalCases,
    successRate: successRate,
    completedOrders: completedOrders,
    barAssociation: d.barAssociation.trim(),
    organizationName: d.organizationName.trim(),
    services: services,
    reviews: reviews,
  );

  /// Joriy ommaviy profil hali o'qilmagan: faqat qoralama (tasdiq belgisi,
  /// baho, xizmat va sharhlarsiz).
  factory PublicProfile.fromDraft(PublicProfileDraft d) => const PublicProfile(
    name: '',
    sellerType: '',
    verified: false,
    rated: false,
    rating: 0,
    reviewsCount: 0,
    region: '',
    district: '',
    specializations: [],
    languages: [],
    bio: '',
    experienceYears: 0,
    totalCases: 0,
    successRate: 0,
    completedOrders: 0,
    barAssociation: '',
    organizationName: '',
    services: [],
    reviews: [],
  ).withDraft(d);
}

/// Ommaviy xizmat qatori: nomi va kategoriyasi.
class PublicService {
  const PublicService({required this.id, required this.title, required this.categoryTitle});

  final String id;
  final String title;
  final String categoryTitle;

  factory PublicService.fromJson(Map<String, dynamic> j) => PublicService(
    id: str(j['id'] ?? j['service_id']).trim(),
    title: cleanDocTitle(str(j['title'] ?? j['name'])),
    categoryTitle: str(j['category_title']).trim(),
  );
}

/// Mijoz sharhi (`reviews[]`): baho 0 va izoh bo'sh bo'lsa ko'rsatilmaydi.
/// [reply] — sotuvchining shu sharhga javobi (web `normReview`: `reply ??
/// seller_reply ?? payload.reply`); javob yozish yo'li backendda yo'q —
/// faqat ko'rsatiladi.
class PublicReview {
  const PublicReview({
    required this.rating,
    required this.comment,
    required this.author,
    required this.createdAt,
    this.id = '',
    this.reply = '',
  });

  final String id;
  final num rating;
  final String comment;

  /// '' — "Mijoz" deb ko'rsatiladi.
  final String author;
  final DateTime? createdAt;

  /// Sotuvchi javobi ('' — javob yo'q).
  final String reply;

  bool get isShown => rating > 0 || comment.isNotEmpty;

  factory PublicReview.fromJson(Map<String, dynamic> j) {
    final p = dict(j['payload']);
    final author = dict(j['author'] ?? j['client'] ?? j['reviewer']);
    return PublicReview(
      id: str(j['id']).trim(),
      rating: numOf(j['rating'] ?? p['rating']),
      comment: str(j['comment'] ?? p['comment']).trim(),
      author: str(j['author_name'] ?? j['client_name'] ?? j['reviewer_name'] ?? author['name'] ?? p['client_name'])
          .trim(),
      createdAt: dateOf(j['created_at'] ?? p['rated_at']),
      reply: str(j['reply'] ?? j['seller_reply'] ?? p['reply']).trim(),
    );
  }
}

/// "Profilni tahrirlash" → "Ko'rish": hali saqlanmagan tahrir (web
/// `MarketPreviewModal`, `profile` qoralamasi) — mijoz ko'radigan maydonlar.
/// Tasdiq belgisi, baho, xizmatlar va sharhlar tahrirda o'zgarmaydi — ular
/// joriy ommaviy profildan olinadi ([PublicProfile.withDraft]).
class PublicProfileDraft {
  const PublicProfileDraft({
    required this.name,
    required this.advocate,
    required this.avatarUrl,
    required this.region,
    required this.district,
    required this.specializations,
    required this.languages,
    required this.bio,
    required this.experienceYears,
    required this.totalCases,
    required this.barAssociation,
    required this.organizationName,
  });

  final String name;
  final bool advocate;

  /// Rasm (saqlanmagan bo'lsa ham — `data:image/…` yoki https; '' — yo'q).
  final String avatarUrl;

  /// Viloyat kaliti (`tashkent`, …).
  final String region;
  final String district;
  final List<String> specializations;
  final List<String> languages;
  final String bio;
  final num experienceYears;
  final num totalCases;
  final String barAssociation;
  final String organizationName;
}
