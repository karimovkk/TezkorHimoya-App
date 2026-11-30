import 'package:tezkor_himoya_app/core/network/json_read.dart';

/// Shoshilinch murojaat: `GET /sos/me` qatori (2026-11-23).
///
/// Web: `law/lib/services/backend.ts` (`normSos`): navbatchi advokat ismi
/// `duty_lawyer.name`, bo'lmasa `assigned_to.name`, bo'lmasa `duty_name`;
/// chat xonasi `chat_room_id`, bo'lmasa `room_id`. Xona bo'lsa — advokat
/// ulandi (chatni ochish mumkin), bo'lmasa so'rov navbatda.
class SosRequest {
  const SosRequest({
    required this.id,
    required this.status,
    required this.category,
    this.dutyName,
    this.roomId,
    this.createdAt,
    this.updatedAt,
  });

  /// Backend holat bermasa.
  static const defaultStatus = 'pending';

  final String id;
  final String status;
  final String category;

  /// Navbatchi advokat ismi (null — hali tayinlanmagan yoki noma'lum).
  final String? dutyName;

  /// Maxfiy chat xonasi (null — advokat hali ulanmagan).
  final String? roomId;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  /// Advokat ulandi: chat xonasi bor.
  bool get connected => roomId != null;

  /// Yakunlangan holatlar.
  static const finishedStatuses = {
    'completed',
    'resolved',
    'closed',
    'done',
    'cancelled',
    'canceled',
    'expired',
    'missed',
    'failed',
    'rejected',
  };

  /// Murojaat yakunlangan.
  bool get isFinished => finishedStatuses.contains(status.toLowerCase());

  factory SosRequest.fromJson(Map<String, dynamic> j) {
    return SosRequest(
      id: str(j['id']),
      status: strOrNull(j['status']) ?? defaultStatus,
      category: str(j['category']),
      // Birinchi bo'sh bo'lmagan ism (`duty_lawyer` bor-u, ismi bo'sh bo'lsa
      // ham `assigned_to` ga qaraladi).
      dutyName:
          strOrNull(dict(j['duty_lawyer'])['name']) ??
          strOrNull(dict(j['assigned_to'])['name']) ??
          strOrNull(j['duty_name']) ??
          // `GET /sos/me` (2026-11-23): operator.
          strOrNull(dict(j['operator'])['name']) ??
          strOrNull(j['operator_name']),
      // Web `chat_room_id ?? room_id`; bo'sh `chat_room_id` yonida `room_id`
      // bo'lsa, xona baribir bor — u olinadi.
      roomId: strOrNull(pick(j, const ['chat_room_id', 'room_id'])),
      createdAt: dateOf(pick(j, const ['created_at', 'createdAt'])),
      updatedAt: dateOf(pick(j, const ['updated_at', 'updatedAt'])),
    );
  }
}
