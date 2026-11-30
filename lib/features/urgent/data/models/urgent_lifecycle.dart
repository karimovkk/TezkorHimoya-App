import 'package:tezkor_himoya_app/core/network/json_read.dart';

/// So'rov qayerga o'ta oladi: `lifecycle {next_statuses, active_statuses,
/// final_statuses}`. Ro'yxat endpointlarida bo'lmasligi mumkin.
class UrgentLifecycle {
  const UrgentLifecycle({required this.nextStatuses, required this.activeStatuses, required this.finalStatuses});

  const UrgentLifecycle.empty()
      : nextStatuses = const [],
        activeStatuses = const [],
        finalStatuses = const [];

  final List<String> nextStatuses;
  final List<String> activeStatuses;
  final List<String> finalStatuses;

  bool get isEmpty => nextStatuses.isEmpty && activeStatuses.isEmpty && finalStatuses.isEmpty;

  factory UrgentLifecycle.fromJson(Object? v) {
    final j = dict(v);
    return UrgentLifecycle(
      nextStatuses: strList(j['next_statuses']),
      activeStatuses: strList(j['active_statuses']),
      finalStatuses: strList(j['final_statuses']),
    );
  }
}
