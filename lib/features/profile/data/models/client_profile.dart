import 'package:tezkor_himoya_app/core/network/json_read.dart';

/// Hisob ma'lumotlari: `GET /clients/me` (har qanday rol uchun) va
/// `PUT /clients/me` javobi.
///
/// Web: `normClientProfile` (`law/lib/services/backend.ts`). Telefon va
/// `lexgo_id` faqat o'qiladi (`lexgo_id` — `/auth/me` dan).
class ClientProfile {
  const ClientProfile({required this.name, required this.phone, required this.email, required this.avatarUrl});

  final String name;

  /// Egasining o'z raqami (E.164).
  final String phone;
  final String email;

  /// `data:image/...;base64,...` (ilova shunday yuboradi) yoki https havola.
  final String avatarUrl;

  factory ClientProfile.fromJson(Map<String, dynamic> j) => ClientProfile(
    name: str(j['name']).trim(),
    phone: str(j['phone']).trim(),
    email: str(j['email']).trim(),
    avatarUrl: str(j['avatar_url']).trim(),
  );
}
