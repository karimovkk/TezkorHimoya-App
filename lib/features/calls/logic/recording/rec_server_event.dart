import 'package:tezkor_himoya_app/core/network/json_read.dart';

/// Backend yozib olish hodisalari (qo'ng'iroq signal socketi
/// `/ws/secure-chats/{room}/calls/{call}` va `/ws/users/me`). Web
/// `CallRoom.tsx` — maydon nomlari "aniq kelishilmagan", shuning uchun har
/// biri bir nechta kalitdan izlanadi: avval yuqori qatlam, keyin `payload`,
/// `data`, `call`, `recording` ichida.
///
/// Backend 2026-11-21 (MOBILE §7.2): `call.recording_consent_updated` va
/// `call.recording_stopped` ham keladi (`{event, room_id, call_id, call, ...}`).
/// Ularning qo'shimcha maydonlari hujjatlanmagan (backend savoli 5) —
/// faqat mavjud kalitlar o'qiladi, yangi maydon o'ylab chiqarilmaydi.
sealed class RecServerEvent {
  const RecServerEvent();

  static const requestedEvent = 'call.recording_requested';
  static const permissionEvent = 'call.recording_permission_updated';
  static const startedEvent = 'call.recording_started';
  static const consentEvent = 'call.recording_consent_updated';
  static const stoppedEvent = 'call.recording_stopped';

  /// Ruxsat ro'yxatiga (`chat_call_events.dart`) qo'shiladigan hodisalar.
  static const events = {requestedEvent, permissionEvent, startedEvent, consentEvent, stoppedEvent};

  static const _nests = ['payload', 'data', 'call', 'recording'];

  /// Hodisa nomi: `event`, bo'lmasa `type`.
  static String nameOf(Map<String, dynamic> frame) => str(pick(frame, const ['event', 'type'])).trim();

  /// Kadr shu qo'ng'iroqqa tegishlimi (`CallController._onCallEvent` qoidasi:
  /// xona yoki qo'ng'iroq id'si bo'lsa — mos kelishi shart; ikkalasi ham
  /// bo'lmasa — signal socketining o'z kadri, ya'ni tegishli).
  static bool belongsTo(
    Map<String, dynamic> frame, {
    required String roomId,
    required String callId,
    bool requireIds = false,
  }) {
    final room = _find(frame, const ['room_id', 'secure_chat_id', 'chat_room_id']);
    final call = _find(frame, const ['call_id']).isNotEmpty
        ? _find(frame, const ['call_id'])
        : str(pick(dict(frame['call']), const ['id'])).trim();
    if (room.isEmpty && call.isEmpty) return !requireIds;
    if (room.isNotEmpty && roomId.isNotEmpty && room != roomId) return false;
    if (call.isNotEmpty && callId.isNotEmpty && call != callId) return false;
    return true;
  }

  /// `call.recording_*` kadri → hodisa (boshqa kadr yoki keraksiz maydonlar yo'q → null).
  static RecServerEvent? parse(Map<String, dynamic> frame) {
    switch (nameOf(frame)) {
      case requestedEvent:
        final uid = _find(frame, const ['recording_requested_by_user_id', 'requested_by_user_id', 'user_id']);
        if (uid.isEmpty) return null;
        final mode = _find(frame, const ['mode']) == 'screen' ? 'screen' : 'audio';
        return RecRequested(
          userId: uid,
          mode: mode,
          name: _find(frame, const ['name', 'user_name']),
          consentRequiredUserIds: _ids(frame, 'consent_required_user_ids'),
        );
      case permissionEvent:
        final status = _find(frame, const ['recording_status', 'status']).toLowerCase();
        final allowed = _flag(frame, 'allowed') || status == 'allowed';
        return RecPermissionUpdated(
          allowed: allowed,
          requesterId: _find(frame, const ['recording_requested_by_user_id', 'requested_by_user_id']),
          allowedById: _find(frame, const ['recording_allowed_by_user_id', 'user_id']),
        );
      case startedEvent:
        final uid = _find(frame, const ['recording_started_by_user_id', 'user_id']);
        return uid.isEmpty ? null : RecStarted(userId: uid);
      case consentEvent:
        return RecConsentUpdated(userId: _find(frame, const ['user_id']));
      case stoppedEvent:
        return RecStopped(
          userId: _find(frame, const ['recording_started_by_user_id', 'user_id']),
          stoppedById: _find(frame, const ['stopped_by_user_id', 'recording_stopped_by_user_id']),
        );
    }
    return null;
  }

  /// Birinchi bo'sh bo'lmagan qiymat: yuqori qatlam, keyin ichki lug'atlar.
  static String _find(Map<String, dynamic> frame, List<String> keys) {
    final top = strOrNull(pick(frame, keys));
    if (top != null) return top;
    for (final n in _nests) {
      final inner = frame[n];
      if (inner is! Map) continue;
      final v = strOrNull(pick(dict(inner), keys));
      if (v != null) return v;
    }
    return '';
  }

  /// Id'lar ro'yxati: yuqori qatlamda, bo'lmasa ichki lug'atlarda (takrorsiz).
  static List<String> _ids(Map<String, dynamic> frame, String key) {
    Object? raw = frame[key];
    if (raw is! List) {
      for (final n in _nests) {
        final inner = frame[n];
        if (inner is Map && inner[key] is List) {
          raw = inner[key];
          break;
        }
      }
    }
    final out = <String>[];
    for (final v in listOf(raw)) {
      final id = str(v).trim();
      if (id.isNotEmpty && !out.contains(id)) out.add(id);
    }
    return out;
  }

  /// `allowed === true` (web) — yuqori qatlamda yoki ichkarida.
  static bool _flag(Map<String, dynamic> frame, String key) {
    if (frame[key] == true) return true;
    for (final n in _nests) {
      final inner = frame[n];
      if (inner is Map && inner[key] == true) return true;
    }
    return false;
  }
}

/// `call.recording_requested` — kimdir ruxsat so'radi.
final class RecRequested extends RecServerEvent {
  const RecRequested({
    required this.userId,
    this.mode = 'audio',
    this.name = '',
    this.consentRequiredUserIds = const [],
  });

  final String userId;
  final String mode;
  final String name;

  /// `consent_required_user_ids` (backend 2026-11-23): kimning roziligi kerak.
  final List<String> consentRequiredUserIds;
}

/// `call.recording_permission_updated` — advokat javob berdi.
final class RecPermissionUpdated extends RecServerEvent {
  const RecPermissionUpdated({required this.allowed, this.requesterId = '', this.allowedById = ''});

  final bool allowed;

  /// So'ragan ('' — noma'lum).
  final String requesterId;

  /// Javob bergan ('' — noma'lum).
  final String allowedById;
}

/// `call.recording_started` — kimdir yozishni boshladi.
final class RecStarted extends RecServerEvent {
  const RecStarted({required this.userId});

  final String userId;
}

/// `call.recording_consent_updated` — kimdir rozilik berdi yoki rad etdi
/// (qaysi biri — hujjatlanmagan). Advokat kutayotgan bo'lsa, `recording/start`
/// qayta so'raladi: server javobi haqiqat.
final class RecConsentUpdated extends RecServerEvent {
  const RecConsentUpdated({this.userId = ''});

  /// Kim haqida ('' — noma'lum).
  final String userId;
}

/// `call.recording_stopped` — yozuv to'xtadi. [userId] — kimning yozuvi
/// (`recording_started_by_user_id` / `user_id`; '' — noma'lum: faqat server
/// belgisidan ko'ringan yozuvlar olib tashlanadi).
final class RecStopped extends RecServerEvent {
  const RecStopped({this.userId = '', this.stoppedById = ''});

  final String userId;

  /// Kim to'xtatdi (`stopped_by_user_id`; '' — noma'lum). Belgi [userId]
  /// bo'yicha olib tashlanadi: tashkilotchi boshqaning yozuvini to'xtatishi mumkin.
  final String stoppedById;
}
