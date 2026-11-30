import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/calls/active_call.dart';
import 'package:tezkor_himoya_app/core/calls/call_session.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/storage/prefs.dart';
import 'package:tezkor_himoya_app/core/providers.dart';

import 'package:tezkor_himoya_app/features/meetings/data/meetings_repository.dart';
import 'package:tezkor_himoya_app/features/meetings/data/models/meeting_item.dart';
import 'package:tezkor_himoya_app/features/meetings/logic/meeting_rules.dart';

/// Yangi uchrashuv ochilmadi — sababi (web `MeetingLauncher.start` xato
/// xaritasi): 402 — imkoniyat hisobda yoqilmagan; 403 — tashkilotchilik yopiq
/// (forma yashiriladi); 405/501 — imkoniyat hali yoqilmagan; qolgani — oddiy xato.
enum MeetingCreateFailure { notEnabled, forbidden, unavailable, other }

MeetingCreateFailure meetingCreateFailureOf(Object e) {
  if (e is! ApiError) return MeetingCreateFailure.other;
  if (e.status == 402) return MeetingCreateFailure.notEnabled;
  if (e.isForbidden) return MeetingCreateFailure.forbidden;
  if (e.status == 405 || e.status == 501) return MeetingCreateFailure.unavailable;
  return MeetingCreateFailure.other;
}

/// Uchrashuv amallari (ekranlar shu orqali — repository va sessiya).
class MeetingActions {
  MeetingActions(this._ref);

  final Ref _ref;

  String get _me => _ref.read(sessionProvider).user?.id ?? '';

  /// Shu uchrashuv hozir ochiq qo'ng'iroqmi (kichraytirilgan bo'lsa ham).
  static bool inCall(ActiveCall? c, String callId) => c != null && callId.isNotEmpty && c.session.sessionId == callId;

  /// Qo'shilish: join-token → [CallSession]; tashkilotchi — `caller_user_id`
  /// men bo'lsam (web `rejoin`: `isCaller: c.callerUserId === session.id`).
  Future<CallSession> join(MeetingItem m) => joinIds(
    roomId: m.roomId,
    callId: m.callId,
    callType: m.callType,
    title: m.title,
    isCaller: MeetingRules.mine(m, _me),
  );

  Future<CallSession> joinIds({
    required String roomId,
    required String callId,
    String callType = 'video',
    String title = '',
    bool isCaller = false,
  }) => _ref
      .read(meetingsRepositoryProvider)
      .join(roomId: roomId, callId: callId, callType: callType, title: title, isCaller: isCaller);

  /// Yangi video uchrashuv (men — tashkilotchi). Xato — [ApiError]
  /// ([meetingCreateFailureOf] bilan tasniflanadi).
  Future<CallSession> create({required List<String> participantIds, required String title}) =>
      _ref.read(meetingsRepositoryProvider).create(me: _me, participantIds: participantIds, title: title);

  /// Ilova yopilib qolgan qo'ng'iroq yozuvi (`Prefs.activeCall`) — shu
  /// hisobniki bo'lsa, `call_id` si ("qaytasizmi?" kartasi uchun).
  String? recordCallId() {
    final Prefs prefs;
    try {
      prefs = _ref.read(prefsProvider);
    } catch (_) {
      // `main()` dagi Prefs ba'zi testlarda yo'q.
      return null;
    }
    final r = prefs.activeCall;
    if (r == null) return null;
    final owner = r['user_id'];
    if (owner is String && owner.isNotEmpty && owner != _me) return null;
    final id = r['call_id'];
    return id is String && id.isNotEmpty ? id : null;
  }
}

final meetingActionsProvider = Provider<MeetingActions>(MeetingActions.new);
