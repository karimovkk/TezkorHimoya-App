import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/calls/active_call.dart';
import 'package:tezkor_himoya_app/core/security/app_lock_controller.dart';
import 'package:tezkor_himoya_app/features/calls/logic/ringing_call.dart';
import 'package:tezkor_himoya_app/features/calls/logic/waiting_call.dart';

/// Ilova qulfi (yoki telefon qulfi) ustida ko'rsatiladigan qo'ng'iroq bormi:
/// davom etayotgan qo'ng'iroq yoki ilova jiringlatayotgan kiruvchi qo'ng'iroq
/// (egasi qarori 2026-11-21: qulf turganda ham javob berish va qo'ng'iroq
/// tugmalari ishlaydi, ma'lumotlar qulf ortida qoladi).
final lockedCallPresentProvider = Provider<bool>((ref) {
  final active = ref.watch(activeCallProvider.select((c) => c != null));
  final ringing = ref.watch(ringingCallProvider.select((r) => r != null));
  return active || ringing;
});

/// Ilova qulfi ustidagi qo'ng'iroq qatlami yig'ilgan: foydalanuvchi "Qulfni
/// ochish" ni bosdi — PIN klaviatura ko'rinadi, tepada «Qo'ng'iroqqa
/// qaytish · 03:12». Yangi qo'ng'iroq, yangi jiringlash, ikkinchi qo'ng'iroq
/// yoki qulf ochilishi — qatlam yana ochiq holatga qaytadi.
final lockedCallCollapsedProvider = NotifierProvider<LockedCallCollapsed, bool>(LockedCallCollapsed.new);

class LockedCallCollapsed extends Notifier<bool> {
  @override
  bool build() {
    ref.watch(activeCallProvider.select((c) => c?.id));
    ref.watch(ringingCallProvider.select((r) => r?.call.callId));
    ref.watch(waitingCallProvider.select((w) => w?.call.callId));
    ref.watch(appLockProvider.select((s) => s.blocksContent));
    return false;
  }

  /// "Qulfni ochish" — PIN klaviatura ko'rinsin.
  void collapse() {
    if (!state) state = true;
  }

  /// «Qo'ng'iroqqa qaytish» — qo'ng'iroq yana qulf ustida.
  void expand() {
    if (state) state = false;
  }
}
