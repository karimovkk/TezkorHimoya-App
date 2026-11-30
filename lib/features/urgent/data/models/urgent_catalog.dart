import 'package:tezkor_himoya_app/core/network/json_read.dart';

import 'package:tezkor_himoya_app/features/urgent/data/models/urgent_group.dart';
import 'package:tezkor_himoya_app/features/urgent/data/models/urgent_service.dart';

/// Tezkor advokat katalogi: `GET /urgent-advokat/catalog`.
///
/// Web: `getUrgentCatalog` (`lib/services/backend.ts`). Standart uchrashuv —
/// 30 daqiqa.
class UrgentCatalog {
  const UrgentCatalog({
    required this.title,
    required this.meetingDefaultMinutes,
    required this.services,
    required this.groups,
  });

  final String title;
  final int meetingDefaultMinutes;
  final List<UrgentService> services;
  final List<UrgentGroup> groups;

  UrgentService? service(String key) {
    for (final s in services) {
      if (s.key == key) return s;
    }
    return null;
  }

  factory UrgentCatalog.fromJson(Object? body) {
    final j = dict(body);
    return UrgentCatalog(
      title: str(j['title']).trim(),
      meetingDefaultMinutes: intOf(j['meeting_default_minutes'], 30),
      services: mapList(
        listFrom(body, const ['services', 'items', 'data']),
        UrgentService.fromJson,
      ).where((s) => s.key.isNotEmpty).toList(),
      groups: mapList(j['groups'], UrgentGroup.fromJson).where((g) => g.isValid).toList(),
    );
  }
}
