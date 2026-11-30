import 'package:flutter/foundation.dart' show listEquals;

import 'package:tezkor_himoya_app/core/network/json_read.dart';

/// Yozib olish kelishuvi (server yozuvi): kim so'radi, kim ruxsat berdi, kim
/// boshladi. Yozuvning o'zi qurilmada qoladi — backend faqat kelishuvni
/// saqlaydi va xonaga `call.recording_requested` / `_permission_updated` /
/// `_started` bilan tarqatadi. Xodim, advokat va yurist darhol yozadi; mijoz
/// avval so'raydi (`POST .../recording-request`), tasdiqlovchi javob beradi
/// (`PATCH .../recording-permission`).
///
/// Web: `normRecordingState` (`lib/services/backend.ts`), hodisa kalitlari —
/// `CallRoom.tsx` (`allowed === true || recording_status === "allowed"`).
class CallRecordingState {
  const CallRecordingState({
    this.status = '',
    this.requestedByUserId = '',
    this.allowedByUserId = '',
    this.startedByUserId = '',
    this.allowed = false,
    this.mode = '',
    this.stoppedByUserId = '',
    this.consentRequiredUserIds = const [],
  });

  /// Yozuv haqida hech narsa yo'q.
  static const none = CallRecordingState();

  /// `recording_status` (kichik harfda). Qiymatlari hujjatlanmagan — ma'nosi
  /// aniq bittasi `allowed`.
  final String status;
  final String requestedByUserId;
  final String allowedByUserId;
  final String startedByUserId;

  /// Ruxsat berilgan: `allowed: true` yoki holat `allowed`.
  final bool allowed;

  /// `recording_mode` (backend 2026-11-23): `server` — Tezkor Himoya'dagi
  /// nusxa (LiveKit), `local_audio` — faqat telefonda ('' — aytilmagan).
  final String mode;

  /// `recording_stopped_by_user_id`: kim to'xtatdi ('' — noma'lum).
  final String stoppedByUserId;

  /// `consent_required_user_ids`: roziligi kerak bo'lganlar (ilovadagi mijozlar).
  final List<String> consentRequiredUserIds;

  /// Telefondagi yozuv (serverda nusxa yo'q — matnga o'girib bo'lmaydi).
  bool get isLocalOnly => mode == 'local_audio';

  /// Kimdir yozib olmoqda (server kim boshlaganini biladi).
  bool get isRecording => startedByUserId.isNotEmpty;

  /// Endpoint javobi (`PATCH .../recording-permission`, `POST .../recording/start`):
  /// holat `recording_status`, u bo'lmasa `status` (web `normRecordingState`).
  factory CallRecordingState.fromJson(Map<String, dynamic> d) =>
      _read(d, pickDefined(d, const ['recording_status', 'status']));

  /// CallSessionOut ichidan: faqat `recording_status` (u yerdagi `status` —
  /// qo'ng'iroqning o'z holati).
  factory CallRecordingState.fromCall(Map<String, dynamic> d) => _read(d, d['recording_status']);

  /// Yozib olish hodisasi (`call.recording_requested` /
  /// `call.recording_permission_updated` / `call.recording_started`): kalitlar
  /// web'dagi tartibda, oxirgi zaxira — hodisaning `user_id` si (faqat shu
  /// hodisa egasining maydonida: so'rovda — so'ragan, ruxsatda — ruxsat bergan,
  /// boshlanishda — boshlagan).
  factory CallRecordingState.fromEvent(String event, Map<String, dynamic> d) {
    final userId = str(d['user_id']).trim();
    String who(List<String> keys, String suffix) {
      final v = str(pick(d, keys)).trim();
      return v.isNotEmpty || !event.endsWith(suffix) ? v : userId;
    }

    final base = _read(d, pickDefined(d, const ['recording_status', 'status']));
    return CallRecordingState(
      status: base.status,
      requestedByUserId: who(const ['recording_requested_by_user_id', 'requested_by_user_id'], 'recording_requested'),
      allowedByUserId: who(const ['recording_allowed_by_user_id'], 'recording_permission_updated'),
      startedByUserId: who(const ['recording_started_by_user_id'], 'recording_started'),
      allowed: base.allowed,
      mode: base.mode,
      stoppedByUserId: str(pick(d, const ['recording_stopped_by_user_id', 'stopped_by_user_id'])).trim(),
      consentRequiredUserIds: base.consentRequiredUserIds,
    );
  }

  static CallRecordingState _read(Map<String, dynamic> d, Object? status) {
    final s = str(status).trim().toLowerCase();
    return CallRecordingState(
      status: s,
      requestedByUserId: str(d['recording_requested_by_user_id']).trim(),
      allowedByUserId: str(d['recording_allowed_by_user_id']).trim(),
      startedByUserId: str(d['recording_started_by_user_id']).trim(),
      allowed: d['allowed'] == true || s == 'allowed',
      mode: str(d['recording_mode']).trim().toLowerCase(),
      stoppedByUserId: str(d['recording_stopped_by_user_id']).trim(),
      consentRequiredUserIds: idsOf(d['consent_required_user_ids']),
    );
  }

  /// Takrorsiz, bo'sh bo'lmagan id'lar ro'yxati.
  static List<String> idsOf(Object? raw) {
    final out = <String>[];
    for (final v in listOf(raw)) {
      final id = str(v).trim();
      if (id.isNotEmpty && !out.contains(id)) out.add(id);
    }
    return List.unmodifiable(out);
  }

  @override
  bool operator ==(Object other) =>
      other is CallRecordingState &&
      other.status == status &&
      other.requestedByUserId == requestedByUserId &&
      other.allowedByUserId == allowedByUserId &&
      other.startedByUserId == startedByUserId &&
      other.allowed == allowed &&
      other.mode == mode &&
      other.stoppedByUserId == stoppedByUserId &&
      listEquals(other.consentRequiredUserIds, consentRequiredUserIds);

  @override
  int get hashCode => Object.hash(
    status,
    requestedByUserId,
    allowedByUserId,
    startedByUserId,
    allowed,
    mode,
    stoppedByUserId,
    Object.hashAll(consentRequiredUserIds),
  );
}
