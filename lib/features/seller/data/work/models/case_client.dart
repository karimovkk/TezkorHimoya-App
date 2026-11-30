import 'package:tezkor_himoya_app/core/network/json_read.dart';

/// Advokat mijozi (`GET /lawyers/me/clients`) — ishlarda mijoz ismini
/// ko'rsatish uchun faqat id va ism o'qiladi (telefon ko'rsatilmaydi).
///
/// Web: `getLawyerClients` (`law/lib/services/backend.ts`).
class CaseClient {
  const CaseClient({required this.id, required this.name});

  /// Platforma mijozlari uchun — foydalanuvchi id.
  final String id;
  final String name;

  factory CaseClient.fromJson(Map<String, dynamic> d) => CaseClient(id: str(d['id']), name: str(d['name']));
}
