import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../session/session_controller.dart';

/// Qo'ng'iroq bo'limi hozir jiringlatayotgan (ilova bo'yi banner, to'liq ekran
/// yoki qulf ustida ko'rsatayotgan) kiruvchi qo'ng'iroq ID'si; null — yo'q.
///
/// Yadroda: chat xonasi shu qo'ng'iroq uchun o'z kiruvchi kartasini
/// ko'rsatmaydi — "Qabul qilish" / "Rad etish" ilovada bitta joyda (aks holda
/// chatdagi rad etish jiringlashni to'xtatmasdi). Yozadi faqat qo'ng'iroq
/// bo'limi (`IncomingCallListener`).
final ringingCallIdProvider = NotifierProvider<RingingCallIdController, String?>(RingingCallIdController.new);

class RingingCallIdController extends Notifier<String?> {
  @override
  String? build() => null;

  void set(String? callId) {
    final id = callId == null || callId.trim().isEmpty ? null : callId.trim();
    if (state != id) state = id;
  }
}

/// Ilova bo'yi jiringlash hal qilgan qo'ng'iroqlar (qabul, rad etish, javobsiz,
/// boshqa qurilmada javob, chaqiruvchi qo'ydi): chat xonasi ularning kiruvchi
/// kartasini qayta ko'rsatmaydi — banner yopilgach chatdagi karta yana chiqib,
/// bir qo'ng'iroqqa ikki marta javob so'ralmasin. Jiringlash hal bo'lmasdan
/// olib tashlansa (sahifa uni ko'rsata olmadi) — bu yerga tushmaydi, chat
/// kartasi ishlayveradi.
///
/// Yozadi faqat qo'ng'iroq bo'limi (kuzatuvchining `settle`); shu sessiya
/// uchun, ko'pi bilan [SettledRingsController.keep] ta (eng eskisi tushadi).
final settledRingsProvider = NotifierProvider<SettledRingsController, Set<String>>(SettledRingsController.new);

class SettledRingsController extends Notifier<Set<String>> {
  static const keep = 100;

  @override
  Set<String> build() {
    // Hisob almashsa (yoki chiqilsa) — boshqa hisobniki qolmasin.
    ref.watch(sessionProvider.select((s) => s.isSignedIn ? s.user?.id : null));
    return const <String>{};
  }

  void add(String callId) {
    final id = callId.trim();
    if (id.isEmpty || state.contains(id)) return;
    final next = [...state, id];
    state = Set.unmodifiable(next.length > keep ? next.sublist(next.length - keep) : next);
  }
}
