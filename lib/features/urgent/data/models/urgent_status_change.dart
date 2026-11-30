import 'package:tezkor_himoya_app/core/network/json_read.dart';

/// Holat tarixi elementi (`payload.status_history[]`), eskidan yangiga.
class UrgentStatusChange {
  const UrgentStatusChange({required this.from, required this.to, required this.byUserId, required this.at});

  final String from;
  final String to;
  final String byUserId;
  final DateTime? at;

  factory UrgentStatusChange.fromJson(Map<String, dynamic> j) => UrgentStatusChange(
        from: str(j['from']).trim(),
        to: str(j['to']).trim(),
        byUserId: str(j['changed_by_user_id']).trim(),
        at: dateOf(j['changed_at']),
      );
}
