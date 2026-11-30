import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/config/client_platform.dart';
import 'package:tezkor_himoya_app/core/network/api_client.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/network/json_read.dart';
import 'package:tezkor_himoya_app/core/providers.dart';

/// `POST …/recording/start` natijasi.
sealed class RecStartResult {
  const RecStartResult();
}

/// Server yozuv boshlanganini belgiladi.
final class RecStartOk extends RecStartResult {
  const RecStartOk();
}

/// `409 recording_consent_required` (backend 2026-11-21, MOBILE §7.5):
/// ilovadagi mijoz(lar) hali rozilik bermagan — [pendingUserIds].
final class RecStartConsentRequired extends RecStartResult {
  const RecStartConsentRequired(this.pendingUserIds);

  final List<String> pendingUserIds;
}

/// Boshqa xato (tarmoq, 5xx, 403, 404, 405 …): yozuv hozirgidek telefonda
/// davom etadi ("best-effort"). [error] — sababi (ko'rsatilmaydi).
final class RecStartFailed extends RecStartResult {
  const RecStartFailed([this.error]);

  final Object? error;
}

/// Qo'ng'iroqda yozib olishning backend yozuvlari — web `lib/services/backend.ts`
/// (`requestCallRecording`, `setCallRecordingPermission`,
/// `startCallRecordingServer`). Yozuvning o'zi telefonda, bu so'rovlar kim
/// so'radi / ruxsat berdi / boshladi ni serverda belgilaydi va xonaga
/// `call.recording_*` hodisasini yuboradi.
///
/// [request] va [permission] — ixtiyoriy ("best-effort"): xato yutiladi
/// (`false`). [start] — natijasi turi bilan ([RecStartResult]): backend
/// ilovadagi mijozning roziligini talab qilsa (`409
/// recording_consent_required`), yozuv rozilik kelguncha boshlanmaydi.
/// Xona yoki qo'ng'iroq id'si bo'sh bo'lsa so'rov yuborilmaydi. 403 sessiyaga
/// hodisa yubormaydi ([ApiClient.withSilentForbidden]): fondagi yozuv
/// `/auth/me` ni qayta o'qitib, ochiq qo'ng'iroq ekranini yopib qo'ymasin.
///
/// Mijoz roziligi — [consent] (`POST …/recording-consent`). Tanasi
/// hujjatlanmagan (backend savoli 1): ilovaning taklifi `{allowed, mode}`
/// (`docs/BACKEND_VAZIFALAR.md`) bilan tayyorlangan, lekin [consentEnabled]
/// (`ClientPlatform.headerEnabled`, egasi qarori 7) yoqilmaguncha
/// chaqirilmaydi — sarlavha va rozilik bitta o'zgarishda yoqiladi.
///
/// DIQQAT: production'da haqiqiy holat yozadi — avtomatik testlar va
/// sayohatlar faqat soxta [ApiClient] bilan.
class RecordingApi {
  const RecordingApi(this._api);

  final ApiClient _api;

  static String _e(String s) => Uri.encodeComponent(s);

  static String path(String roomId, String callId) => '/secure-chats/${_e(roomId)}/calls/${_e(callId)}';

  /// Rozilik talab qilinganda keladigan kod.
  static const consentRequiredCode = 'recording_consent_required';

  /// Mijozning rozilik so'rovi yuboriladimi: `X-Client-Platform` bilan bitta
  /// kalit ([ClientPlatform.headerEnabled]) — hozir o'chiq (backend savoli 1).
  static bool get consentEnabled => ClientPlatform.enabled;

  /// Telefondagi yozuv turi (backend 2026-11-23, Q45/Q52): `local_audio` —
  /// Tezkor Himoya'ga hech narsa yuklanmaydi (rozilik matniga mos). Standart
  /// `server` — LiveKit nusxasi; ilova uni so'ramaydi.
  static const localMode = 'local_audio';

  /// Mijoz yozib olishga ruxsat so'raydi: `POST …/recording-request {mode}`.
  Future<bool> request(String roomId, String callId, {String mode = localMode}) =>
      _safe(roomId, callId, () => _api.post('${path(roomId, callId)}/recording-request', body: {'mode': mode}));

  /// Advokat javobi: `PATCH …/recording-permission {allowed, reason}`.
  Future<bool> permission(String roomId, String callId, {required bool allowed, String reason = ''}) => _safe(
    roomId,
    callId,
    () => _api.patch('${path(roomId, callId)}/recording-permission', body: {'allowed': allowed, 'reason': reason}),
  );

  /// Mijozning javobi: `POST …/recording-consent {allowed, mode}` (rad etish
  /// ham shu yo'l — MOBILE §12 "denial path"). TANASI TAXMIN (backend savoli
  /// 1): faqat [consentEnabled] yoqilganda chaqiriladi; xato yutiladi (`false`).
  Future<bool> consent(String roomId, String callId, {required bool allowed, String mode = localMode}) => _safe(
    roomId,
    callId,
    () => _api.post('${path(roomId, callId)}/recording-consent', body: {'allowed': allowed, 'mode': mode}),
  );

  /// Yozuvni boshlagan odam to'xtatdi: `POST …/recording/stop {}` (backend
  /// 2026-11-23 — `local_audio` yozuvini boshlagan odam ham; serverga
  /// `call.recording_stopped` yuboradi). Ixtiyoriy: xato yutiladi (`false`).
  Future<bool> stop(String roomId, String callId) =>
      _safe(roomId, callId, () => _api.post('${path(roomId, callId)}/recording/stop', body: const <String, dynamic>{}));

  /// Yozuv boshlanmoqda: `POST …/recording/start {}`. Xato yutilmaydi —
  /// [RecStartResult] da: rozilik kerak (409) yoki boshqa xato.
  Future<RecStartResult> start(String roomId, String callId) async {
    if (roomId.trim().isEmpty || callId.trim().isEmpty) return const RecStartFailed();
    try {
      await ApiClient.withSilentForbidden(
        () => _api.post('${path(roomId, callId)}/recording/start', body: const <String, dynamic>{}),
      );
      return const RecStartOk();
    } on ApiError catch (e) {
      final pending = consentPendingOf(e);
      return pending == null ? RecStartFailed(e) : RecStartConsentRequired(pending);
    } catch (e) {
      return RecStartFailed(e);
    }
  }

  /// 409 `recording_consent_required` dan rozilik kutilayotganlar (`detail`
  /// yoki tepadagi `pending_user_ids`); boshqa xato — null.
  static List<String>? consentPendingOf(ApiError e) {
    if (!e.isConflict) return null;
    final detail = dict(e.data['detail']);
    final code = e.errorCode.isNotEmpty ? e.errorCode : str(pick(detail, const ['code']) ?? e.data['code']).trim();
    if (code != consentRequiredCode) return null;
    final raw = detail['pending_user_ids'] ?? e.data['pending_user_ids'];
    final ids = <String>[];
    for (final v in listOf(raw)) {
      final id = str(v).trim();
      if (id.isNotEmpty && !ids.contains(id)) ids.add(id);
    }
    return ids;
  }

  static Future<bool> _safe(String roomId, String callId, Future<dynamic> Function() call) async {
    if (roomId.trim().isEmpty || callId.trim().isEmpty) return false;
    try {
      await ApiClient.withSilentForbidden(call);
      return true;
    } catch (_) {
      return false;
    }
  }
}

final recordingApiProvider = Provider<RecordingApi>((ref) => RecordingApi(ref.read(apiClientProvider)));
