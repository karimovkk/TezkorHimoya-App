import 'package:tezkor_himoya_app/core/network/json_read.dart';

/// Holat tarixidagi bir o'zgarish (`payload.status_history[]`).
class UrgentHistoryStep {
  const UrgentHistoryStep({required this.from, required this.to, required this.at});

  final String from;
  final String to;
  final DateTime? at;

  factory UrgentHistoryStep.fromJson(Map<String, dynamic> h) =>
      UrgentHistoryStep(from: str(h['from']), to: str(h['to']), at: dateOf(h['changed_at']));
}
