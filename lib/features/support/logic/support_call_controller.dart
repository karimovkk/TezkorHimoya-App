import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/calls/call_session.dart';
import 'package:tezkor_himoya_app/core/realtime/user_socket.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';

import '../data/models/support_call_ring.dart';
import '../data/support_repository.dart';

/// Murojaat ichidagi operator qo'ng'irog'i kartasi (web `SupportChat`
/// `ring`), murojaat id si bo'yicha:
///
/// - shu murojaatga `support.call_created` kelsa (to'g'ridan-to'g'ri yoki
///   bildirishnoma ichida) — «Kiruvchi qo'ng'iroq · Qo'shilish» kartasi;
/// - `call.ended`, `call.participant_joined` yoki tugagan holat kelsa —
///   karta yopiladi;
/// - ilovaga qaytilganda `GET /secure-chats/{room}/calls/{call}`: qo'ng'iroq
///   tugagan yoki men endi "taklif qilingan" emasman — yopiladi;
/// - «Qo'shilish» — join-token → [CallSession] (ekranni bo'lim ochadi).
final supportCallRingProvider = NotifierProvider.autoDispose
    .family<SupportCallRingController, SupportCallRing?, String>(SupportCallRingController.new);

class SupportCallRingController extends Notifier<SupportCallRing?> {
  SupportCallRingController(this.ticketId);

  final String ticketId;

  StreamSubscription<Map<String, dynamic>>? _events;

  SupportRepository get _repo => ref.read(supportRepositoryProvider);

  @override
  SupportCallRing? build() {
    _events = ref.read(userSocketProvider).events.listen(_onEvent);
    ref.onDispose(() => _events?.cancel());
    return null;
  }

  void _onEvent(Map<String, dynamic> e) {
    final ring = SupportCallRing.fromEvent(e);
    if (ring != null) {
      if (ring.ticketId != ticketId) return;
      if (ring.isOver) {
        if (state?.callId == ring.callId) state = null;
      } else {
        state = ring;
      }
      return;
    }
    final cur = state;
    if (cur != null && cur.closedBy(e)) state = null;
  }

  /// "×" — karta yopiladi (qo'ng'iroq o'zi davom etadi).
  void dismiss() => state = null;

  /// Qo'ng'iroq holati qayta tekshiriladi (ilovaga qaytilganda).
  Future<void> recheck() async {
    final cur = state;
    if (cur == null) return;
    final me = ref.read(sessionProvider).user?.id ?? '';
    try {
      final c = await _repo.callCheck(cur.roomId, cur.callId, me);
      if (ref.mounted && state?.callId == cur.callId && c.closesRing) state = null;
    } catch (_) {
      // Tekshirib bo'lmadi — karta qoladi (foydalanuvchi o'zi yopadi yoki qo'shiladi).
    }
  }

  /// «Qo'shilish»: join-token → [CallSession]; karta yopiladi. Xato chaqiruvchiga.
  Future<CallSession> join({required String title}) async {
    final cur = state;
    if (cur == null) throw StateError('no support call');
    final session = await _repo.joinCall(cur, title: title);
    if (ref.mounted && state?.callId == cur.callId) state = null;
    return session;
  }
}
