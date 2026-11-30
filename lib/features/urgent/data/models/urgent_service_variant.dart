import 'package:tezkor_himoya_app/core/network/json_read.dart';

/// Xizmatning kanal varianti (`variants[]`): `video` yoki `chat`.
///
/// Web: `normUrgentService` → `variants` (`lib/services/backend.ts`).
class UrgentServiceVariant {
  const UrgentServiceVariant({required this.channel, required this.meetingMinutes});

  /// `video` | `chat`.
  final String channel;

  /// Uchrashuv davomiyligi, daqiqa (chat uchun 0).
  final int meetingMinutes;

  factory UrgentServiceVariant.fromJson(Map<String, dynamic> j) =>
      UrgentServiceVariant(channel: str(j['channel']).trim(), meetingMinutes: intOf(j['meeting_minutes']));
}
