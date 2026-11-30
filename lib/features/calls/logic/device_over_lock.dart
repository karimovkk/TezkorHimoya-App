import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/platform/call_notify.dart';

/// Android: ilova telefon qulfi USTIDA ko'rinmoqda — to'liq ekranli kiruvchi
/// qo'ng'iroqdan (yoki qulf ekranidagi "Javob"dan) ochilgan, telefon hali
/// qulfda (native `overLock` hodisasi, [CallNotify.overLockChanges]).
///
/// Shu payt `app.dart` butun ilova ustiga qo'ng'iroq qatlamini qo'yadi: faqat
/// "Rad etish" / "Qabul qilish" va qo'ng'iroq tugmalari — chat, sahifalar va
/// boshqa ma'lumot qulf ortida qoladi (ilova qulfi o'chiq bo'lsa ham).
/// "Qulfni ochish" — tizimning qulf ochish oynasi ([CallNotify.dismissKeyguard]).
/// iOS va testlarda — doim false.
final deviceOverLockProvider = NotifierProvider<DeviceOverLock, bool>(DeviceOverLock.new);

class DeviceOverLock extends Notifier<bool> {
  @override
  bool build() {
    final notify = ref.read(callNotifyProvider);
    if (!notify.enabled) return false;
    final sub = notify.overLockChanges.listen((on) {
      if (ref.mounted) state = on;
    });
    ref.onDispose(sub.cancel);
    // Ilova qulf ustida ochilgan, hodisa tinglovchidan oldin kelgan bo'lishi mumkin.
    unawaited(
      notify.isOverLock().then((on) {
        if (ref.mounted && on) state = true;
      }),
    );
    return false;
  }
}
