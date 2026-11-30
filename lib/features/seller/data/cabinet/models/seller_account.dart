import 'package:tezkor_himoya_app/core/network/json_read.dart';

/// `GET /clients/me` — hisob yozuvi (barcha rollar uchun): ism, telefon,
/// e-pochta va rasm. Sotuvchida ism va rasm shu yerda saqlanadi, kasbiy
/// ma'lumotlar esa `GET /lawyers/me` da.
class SellerAccount {
  const SellerAccount({required this.name, required this.phone, required this.email, required this.avatarUrl});

  final String name;

  /// E.164 (`+998…`); ekranda faqat egasiga to'liq ko'rinadi.
  final String phone;
  final String email;

  /// `data:image/…;base64,…` yoki https; '' — rasm yo'q.
  final String avatarUrl;

  factory SellerAccount.fromJson(Map<String, dynamic> j) => SellerAccount(
    name: str(j['name']).trim(),
    phone: str(j['phone']).trim(),
    email: str(j['email']).trim(),
    avatarUrl: str(j['avatar_url']).trim(),
  );
}
