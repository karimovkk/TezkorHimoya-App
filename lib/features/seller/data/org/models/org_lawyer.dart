import 'package:tezkor_himoya_app/core/network/json_read.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/cabinet_json.dart';

/// A'zo qo'shishda tanlanadigan mutaxassis (`GET /lawyers` elementi, web
/// `normLawyer` — faqat kerakli maydonlar).
class OrgLawyer {
  const OrgLawyer({
    required this.userId,
    required this.name,
    required this.phone,
    required this.region,
    required this.sellerType,
  });

  final String userId;
  final String name;

  /// To'liq raqam — ekranda yashirilgan ko'rinishda chiqadi.
  final String phone;
  final String region;
  final String sellerType;

  factory OrgLawyer.fromJson(Map<String, dynamic> d) {
    final user = dict(d['user']);
    return OrgLawyer(
      userId: str(firstNonNull([d['user_id'], user['id'], d['id']])).trim(),
      name: str(firstNonNull([d['lawyer_name'], d['name'], user['name'], d['full_name']])).trim(),
      phone: str(firstNonNull([d['phone'], user['phone']])).trim(),
      region: str(d['region']).trim(),
      sellerType: str(d['seller_type']).trim(),
    );
  }

  /// Ro'yxat: o'zi, `lawyers`, `items` yoki `data` ichida; `user_id` siz tashlanadi.
  static List<OrgLawyer> listFromJson(Object? body) => mapList(
    listFrom(body, const ['lawyers', 'items', 'data']),
    OrgLawyer.fromJson,
  ).where((l) => l.userId.isNotEmpty).toList();
}
