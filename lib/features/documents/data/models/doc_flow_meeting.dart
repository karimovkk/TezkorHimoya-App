import 'package:tezkor_himoya_app/core/network/json_read.dart';

/// Hujjat bo'yicha advokat bilan uchrashuv holati. Server uni obyekt yoki
/// oddiy matn ko'rinishida yuboradi (`meeting` / `active_meeting` /
/// `meeting_status`).
class DocFlowMeeting {
  const DocFlowMeeting({
    required this.status,
    required this.active,
    required this.roomId,
    required this.callId,
  });

  final String status;
  final bool active;
  final String roomId;
  final String callId;

  /// Uchrashuv ma'lumoti yo'q bo'lsa — null.
  static DocFlowMeeting? tryParse(Object? raw) {
    final d = raw is Map ? dict(raw) : null;
    final label = raw is String ? raw : (strOrNull(d?['status_label']) ?? str(d?['status']));
    if (d == null && label.isEmpty) return null;
    return DocFlowMeeting(
      status: label,
      active: d != null
          ? boolOf(d['active'] ?? d['is_active'] ?? (str(d['status']) == 'active'))
          : RegExp('active|live|ongoing|davom', caseSensitive: false).hasMatch(label),
      roomId: str(d?['room_id']),
      callId: strOrNull(d?['id']) ?? str(d?['call_id']),
    );
  }
}
