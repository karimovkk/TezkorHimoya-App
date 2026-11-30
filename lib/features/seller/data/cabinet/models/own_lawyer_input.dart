/// `PUT /lawyers/me` tanasi — web `upsertMyLawyer` bilan aynan bir xil
/// maydonlar. Advokat (advokat, advokat_tashkiloti) litsenziya raqami va
/// advokatlik stajini YUBORMAYDI: ular faqat tasdiqlangan guvohnomadan olinadi.
class OwnLawyerInput {
  const OwnLawyerInput({
    required this.advocate,
    required this.region,
    required this.district,
    required this.licenseNumber,
    required this.barAssociation,
    required this.advocateStructure,
    required this.organizationName,
    required this.experienceYears,
    required this.lawyerYears,
    required this.specializations,
    required this.languages,
    required this.bio,
    required this.education,
    required this.totalCases,
    required this.winsCount,
    required this.partialWinsCount,
    this.kept = const {},
  });

  final bool advocate;
  final String region;
  final String district;
  final String licenseNumber;
  final String barAssociation;
  final String advocateStructure;
  final String organizationName;
  final num experienceYears;
  final num lawyerYears;
  final List<String> specializations;
  final List<String> languages;
  final String bio;
  final String education;
  final int totalCases;
  final int winsCount;
  final int partialWinsCount;

  /// Ilovada tahrirlanmaydigan maydonlar (`OwnLawyerProfile.kept`): GET dagi
  /// qiymat aynan qaytariladi, aks holda o'chib ketadi.
  final Map<String, Object> kept;

  Map<String, dynamic> toJson() => {
        ...kept,
        'seller_type': advocate ? 'advokat' : 'yurist',
        'region': region,
        'district': district,
        if (!advocate) 'license_number': licenseNumber,
        'bar_association': barAssociation,
        'advocate_structure': advocateStructure,
        'organization_name': organizationName,
        if (!advocate) 'experience_years': experienceYears,
        'lawyer_experience_years': lawyerYears,
        'specializations': specializations,
        'languages': languages,
        'bio': bio,
        'education': education,
        'total_cases': totalCases,
        'wins_count': winsCount,
        'partial_wins_count': partialWinsCount,
      };
}
