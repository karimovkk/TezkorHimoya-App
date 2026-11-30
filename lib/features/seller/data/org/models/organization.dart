import 'package:tezkor_himoya_app/core/network/json_read.dart';

/// Advokatlar tashkiloti (`GET /organizations` elementi, web `normOrg`).
class Organization {
  const Organization({
    required this.id,
    required this.name,
    required this.organizationType,
    required this.phone,
    required this.inn,
    required this.region,
    required this.address,
    required this.verificationStatus,
    required this.ownerUserId,
  });

  final String id;
  final String name;

  /// `advokat_tashkiloti` va h.k.
  final String organizationType;
  final String phone;

  /// STIR (soliq raqami).
  final String inn;
  final String region;
  final String address;

  /// `pending` | `verified` | `rejected` | … (kichik harflarda).
  final String verificationStatus;
  final String ownerUserId;

  bool get verified => verificationStatus == 'verified' || verificationStatus == 'approved';

  /// [userId] shu tashkilot egasimi (egasi ko'rsatilmagan bo'lsa ham — ha;
  /// web `mine` ro'yxati shunday).
  bool ownedBy(String userId) => ownerUserId.isEmpty || ownerUserId == userId;

  factory Organization.fromJson(Map<String, dynamic> d) => Organization(
    id: str(d['id']).trim(),
    name: str(d['name']).trim(),
    organizationType: str(d['organization_type']).trim(),
    phone: str(d['phone']).trim(),
    inn: str(d['inn']).trim(),
    region: str(d['region']).trim(),
    address: str(d['address']).trim(),
    verificationStatus: str(d['verification_status']).trim().toLowerCase(),
    ownerUserId: str(d['owner_user_id']).trim(),
  );

  /// Ro'yxat: o'zi, `organizations`, `items` yoki `data` ichida; id siz tashlanadi.
  static List<Organization> listFromJson(Object? body) => mapList(
    listFrom(body, const ['organizations', 'items', 'data']),
    Organization.fromJson,
  ).where((o) => o.id.isNotEmpty).toList();
}

/// Yangi tashkilot (`POST /organizations`, web `createOrganization`).
class OrganizationInput {
  const OrganizationInput({
    required this.name,
    this.organizationType = 'advokat_tashkiloti',
    this.phone = '',
    this.inn = '',
    this.region = '',
    this.address = '',
  });

  final String name;
  final String organizationType;

  /// To'liq raqam (`+998…`) yoki bo'sh.
  final String phone;
  final String inn;
  final String region;
  final String address;

  Map<String, dynamic> toJson() => {
    'name': name.trim(),
    'organization_type': organizationType,
    'phone': phone.trim(),
    'inn': inn.trim(),
    'region': region.trim(),
    'address': address.trim(),
  };
}
