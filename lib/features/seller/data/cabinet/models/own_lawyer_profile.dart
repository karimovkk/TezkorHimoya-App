import 'package:tezkor_himoya_app/core/network/json_read.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/cabinet_json.dart';

/// Ilovada ko'rsatilmaydigan va tahrirlanmaydigan, lekin `PUT /lawyers/me`
/// da qaytarilishi shart bo'lgan maydonlar (PUT butun yozuvni almashtiradi —
/// yuborilmasa o'chib ketadi).
const ownLawyerKeptKeys = ['base_hourly_price'];

/// `GET /lawyers/me` — sotuvchining o'z kasbiy profili (web `getMyLawyer`).
class OwnLawyerProfile {
  const OwnLawyerProfile({
    required this.name,
    required this.languages,
    required this.specializations,
    required this.region,
    required this.district,
    required this.bio,
    required this.education,
    required this.licenseNumber,
    required this.barAssociation,
    required this.advocateStructure,
    required this.organizationName,
    this.kept = const {},
    required this.experienceYearsRaw,
    required this.lawyerYears,
    required this.advocateStatusStartedAt,
    required this.advocateStatusVerification,
    required this.advocateStatusVerifiedAt,
    required this.advocateActiveDays,
    required this.advocateActiveYears,
    required this.totalCases,
    required this.winsCount,
    required this.partialWinsCount,
    required this.successRate,
  });

  /// `lawyer_name` (ism hisob yozuvida, bu yerda faqat ko'rsatish uchun).
  final String name;
  final List<String> languages;

  /// Kasbiy yo'nalishlar kalitlari (`family-divorce`, ...).
  final List<String> specializations;
  final String region;
  final String district;
  final String bio;
  final String education;
  final String licenseNumber;
  final String barAssociation;
  final String advocateStructure;
  final String organizationName;

  /// [ownLawyerKeptKeys] — serverdan kelgan qiymatlar, o'zgarishsiz (kelmagani — yo'q).
  final Map<String, Object> kept;

  /// `experience_years` (advokat uchun — tasdiqlangan staj; yurist uchun tajriba).
  final num experienceYearsRaw;

  /// `lawyer_experience_years`.
  final num lawyerYears;

  /// `YYYY-MM-DD` yoki ''.
  final String advocateStatusStartedAt;
  final String advocateStatusVerification;
  final DateTime? advocateStatusVerifiedAt;
  final num? advocateActiveDays;
  final num? advocateActiveYears;
  final int totalCases;
  final int winsCount;
  final int partialWinsCount;
  final num successRate;

  factory OwnLawyerProfile.fromJson(Map<String, dynamic> j) => OwnLawyerProfile(
        name: str(j['lawyer_name']).trim(),
        languages: strList(j['languages']),
        specializations: strList(j['specializations']),
        region: str(j['region']).trim(),
        district: str(j['district']).trim(),
        bio: str(j['bio']),
        education: str(j['education']),
        licenseNumber: str(j['license_number']).trim(),
        barAssociation: str(j['bar_association']).trim(),
        advocateStructure: str(j['advocate_structure']).trim(),
        organizationName: str(j['organization_name']).trim(),
        kept: {
          for (final k in ownLawyerKeptKeys)
            if (j[k] != null) k: j[k] as Object,
        },
        experienceYearsRaw: numOf(j['experience_years']),
        lawyerYears: numOf(j['lawyer_experience_years']),
        advocateStatusStartedAt: dayOf(j['advocate_status_started_at']),
        advocateStatusVerification: str(j['advocate_status_verification_status']).trim(),
        advocateStatusVerifiedAt: dateOf(j['advocate_status_verified_at']),
        advocateActiveDays: numOrNull(j['advocate_active_experience_days']),
        advocateActiveYears: numOrNull(j['advocate_active_experience_years']),
        totalCases: intOf(j['total_cases']),
        winsCount: intOf(j['wins_count']),
        partialWinsCount: intOf(j['partial_wins_count']),
        successRate: numOf(j['success_rate']),
      );

  /// Web: `experience_years || lawyer_experience_years`.
  num get experienceYears => experienceYearsRaw != 0 ? experienceYearsRaw : lawyerYears;
}
