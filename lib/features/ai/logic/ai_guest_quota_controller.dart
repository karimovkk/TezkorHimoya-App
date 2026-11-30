import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/features/ai/data/ai_repository.dart';
import 'package:tezkor_himoya_app/features/ai/logic/ai_limits.dart';

/// Mehmon shu qurilmada javob olgan savollar soni (`Prefs.guestAiQuestions`).
///
/// Foydalanuvchi qarori: mehmon [AiLimits.guestQuestions] ta savol bera
/// oladi, keyin yozish maydoni o'rniga "kirish / ro'yxatdan o'tish" kartasi
/// chiqadi. Server limiti (429 `guest_*_limit_exceeded`) yoki
/// `limit_status.register_offer` ham hisobni to'ldiradi.
/// Bosh sahifa va suhbat ekrani bir xil holatni ko'rishi uchun keepAlive.
final aiGuestQuotaProvider = NotifierProvider<AiGuestQuotaController, int>(AiGuestQuotaController.new);

class AiGuestQuotaController extends Notifier<int> {
  @override
  int build() => ref.read(aiRepositoryProvider).guestQuestions;

  /// Ishlatilgan savollar.
  int get used => state;

  /// Qolgan mehmon savollari.
  int get remaining => (AiLimits.guestQuestions - state).clamp(0, AiLimits.guestQuestions);

  bool get exhausted => state >= AiLimits.guestQuestions;

  /// Javob olingan savolni hisoblaydi.
  Future<void> recordAnswer() async {
    final next = state + 1;
    state = next;
    await ref.read(aiRepositoryProvider).setGuestQuestions(next);
  }

  /// Server limit tugaganini aytdi — kirishgacha yopiladi.
  Future<void> exhaust() async {
    if (state >= AiLimits.guestQuestions) return;
    state = AiLimits.guestQuestions;
    await ref.read(aiRepositoryProvider).setGuestQuestions(AiLimits.guestQuestions);
  }
}
