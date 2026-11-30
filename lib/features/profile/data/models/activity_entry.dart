import 'package:tezkor_himoya_app/core/network/json_read.dart';

/// Xavfsizlik jurnali yozuvi: `GET /auth/security-events` elementi (web
/// `normActivity`). IP — foydalanuvchining o'z yozuvi (faqat egasiga
/// ko'rinadi, endpoint `me`).
class ActivityEntry {
  const ActivityEntry({
    required this.id,
    required this.action,
    this.detail = '',
    this.titleUz = '',
    this.descriptionUz = '',
    this.ip = '',
    this.device = '',
    this.createdAt,
  });

  final String id;

  /// Hodisa nomi (`action` | `type` | `event`), masalan `login`, `new_ip_login`.
  final String action;

  /// Izoh (`detail` | `description` | `message` | matnli `details`).
  final String detail;

  /// Backendning o'zbekcha sarlavhasi va izohi (bo'lsa).
  final String titleUz;
  final String descriptionUz;
  final String ip;

  /// Qurilma (`device` | `device_label` | `user_agent`) — bo'lsa.
  final String device;
  final DateTime? createdAt;

  factory ActivityEntry.fromJson(Map<String, dynamic> d) {
    final details = d['details'];
    final meta = dict(d['meta']);
    return ActivityEntry(
      id: str(d['id']),
      action: str(d['action'] ?? d['type'] ?? d['event']).trim(),
      detail: str(d['detail'] ?? d['description'] ?? d['message'] ?? (details is String ? details : null)).trim(),
      titleUz: str(d['title_uz']).trim(),
      descriptionUz: str(d['description_uz']).trim(),
      ip: str(d['ip'] ?? d['ip_address'] ?? meta['ip']).trim(),
      device: str(d['device'] ?? d['device_label'] ?? d['user_agent'] ?? meta['device'] ?? meta['user_agent']).trim(),
      createdAt: dateOf(d['created_at'] ?? d['createdAt'] ?? d['timestamp']),
    );
  }

  /// Ro'yxat `items` | `data` | `logs` | `events` ichida yoki o'zi massiv.
  static List<ActivityEntry> listFromBody(Object? body) =>
      mapList(listFrom(body, const ['items', 'data', 'logs', 'events']), ActivityEntry.fromJson);
}
