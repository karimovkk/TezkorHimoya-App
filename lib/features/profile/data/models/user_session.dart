import 'package:tezkor_himoya_app/core/network/json_read.dart';

/// Kirish sessiyasi: `GET /auth/sessions` elementi. Qurilma nomini backend
/// User-Agent'dan oladi.
///
/// Web: `listSessions` (`law/lib/services/backend.ts`).
class UserSession {
  const UserSession({
    required this.id,
    required this.deviceLabel,
    required this.ip,
    required this.status,
    required this.lastUsedAt,
    required this.expiresAt,
    required this.current,
  });

  final String id;
  final String deviceLabel;
  final String ip;

  /// Standart `active`.
  final String status;
  final DateTime? lastUsedAt;
  final DateTime? expiresAt;

  /// "Shu qurilma" belgisi; null — backend bu belgini umuman bermagan.
  final bool? current;

  factory UserSession.fromJson(Map<String, dynamic> j) {
    final cur = j['current'] ?? j['is_current'] ?? j['this_device'] ?? j['is_this_device'];
    return UserSession(
      id: str(j['id']),
      deviceLabel: str(pick(j, const ['device_label', 'device'])).trim(),
      ip: str(pick(j, const ['ip', 'ip_address'])).trim(),
      status: (strOrNull(j['status']) ?? 'active').toLowerCase(),
      lastUsedAt: dateOf(pick(j, const ['last_used_at', 'last_active'])),
      expiresAt: dateOf(j['expires_at']),
      current: cur == null ? null : boolOf(cur),
    );
  }
}
