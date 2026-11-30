import 'package:tezkor_himoya_app/core/network/json_read.dart';
import 'package:tezkor_himoya_app/features/calls/data/models/call_quality.dart';

/// `PATCH .../participants/{me}` javobi. Audio qo'ng'iroqda kamera
/// yoqilsa backend qo'ng'iroqni videoga o'tkazadi va yangi `call_type` /
/// `quality_policy` qaytaradi (tekis yoki `call` ichida).
///
/// Web: `updateCallParticipant` (`lib/services/backend.ts`).
class CallPatchResult {
  const CallPatchResult({required this.callType, required this.quality});

  final String callType;
  final CallQuality? quality;

  /// Qo'ng'iroq videoga o'tdi (web: `callType === "video" || quality?.videoEnabled`).
  bool get promotedToVideo => callType == 'video' || (quality?.videoEnabled ?? false);

  factory CallPatchResult.fromJson(Object? body) {
    final d = dict(body);
    final call = dict(d['call']);
    return CallPatchResult(
      callType: str(pick(d, const ['call_type']) ?? pick(call, const ['call_type'])).trim().toLowerCase(),
      quality: CallQuality.fromJson(d['quality_policy'] ?? call['quality_policy']),
    );
  }
}
