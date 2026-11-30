import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Tashqaridan ochish so'rovini ushlab turuvchilar (masalan, ilova qulfi):
/// to'plam bo'sh bo'lmaguncha `app.dart` kutayotgan sahifani ochmaydi,
/// bo'shagach — ochadi.
///
/// Ilova qulfi: qulf yoqilganligi ma'lum bo'lishi bilan (iloji bo'lsa ishga
/// tushishning o'zida) `hold(#appLock)`, muvaffaqiyatli ochilgach
/// `release(#appLock)`. Ikkinchi navbat yaratilmaydi — bitta darvoza.
final launchHoldProvider = NotifierProvider<LaunchHold, Set<Object>>(LaunchHold.new);

class LaunchHold extends Notifier<Set<Object>> {
  @override
  Set<Object> build() => const {};

  void hold(Object owner) {
    if (!state.contains(owner)) state = {...state, owner};
  }

  void release(Object owner) {
    if (state.contains(owner)) state = {...state}..remove(owner);
  }
}
