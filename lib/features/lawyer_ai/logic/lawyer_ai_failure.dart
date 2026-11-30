import 'package:tezkor_himoya_app/core/network/api_error.dart';

/// Savolga javob olinmagani sababi (web `copilotErrorKind` asosida).
enum LawyerAiFailureKind {
  /// Foydalanuvchi to'xtatdi (yoki sahifadan chiqdi) — savol saqlanadi.
  stopped,

  /// Telefon internetga ulanmagan.
  offline,

  /// Javob juda uzoq kutildi (75 s).
  timeout,

  /// 402 — bu imkoniyat hisobda hozircha yoqilmagan.
  notEnabled,

  /// 429 — so'rovlar juda ko'p.
  rate,

  /// 403 `*_copilot_role_required` — bu hisobga yopiq.
  role,

  /// 422 `ai_mode_invalid` — sozlash xatosi (yordamga yozish).
  mode,

  /// 404 — tanlangan ish topilmadi yoki unga ruxsat yo'q (kontekstni uzib,
  /// qayta urinish mumkin).
  notFound,

  /// 422 `ai_action_content_required` — saqlash uchun matn yo'q.
  content,

  /// 5xx — TH AI vaqtincha javob bera olmadi.
  failed,

  /// Boshqasi.
  other,
}

/// Javob olinmadi: sabab.
class LawyerAiFailure {
  const LawyerAiFailure(this.kind);

  final LawyerAiFailureKind kind;

  /// "Qayta urinish" mumkinmi (yopiq hisob, sozlash xatosi va yoqilmagan imkoniyatda — yo'q).
  bool get canRetry => switch (kind) {
    LawyerAiFailureKind.role ||
    LawyerAiFailureKind.mode ||
    LawyerAiFailureKind.notEnabled ||
    LawyerAiFailureKind.content => false,
    _ => true,
  };

  /// Internet xatosi shuncha vaqtdan keyin kelsa — "juda uzoq kutildi"
  /// (`ApiClient` kutish vaqti tugashini ham `network_error` qiladi).
  static const timeoutAfter = Duration(seconds: 30);

  /// Xato → sabab. [elapsed] — savol yuborilgandan beri o'tgan vaqt.
  static LawyerAiFailure of(Object error, {Duration elapsed = Duration.zero}) {
    if (error is! ApiError) return const LawyerAiFailure(LawyerAiFailureKind.other);
    final e = error;
    if (e.isAborted) return const LawyerAiFailure(LawyerAiFailureKind.stopped);
    if (e.status == 0) {
      return LawyerAiFailure(elapsed >= timeoutAfter ? LawyerAiFailureKind.timeout : LawyerAiFailureKind.offline);
    }
    final text = '${e.errorCode} ${e.message ?? ''}';
    if (e.status == 403) {
      final role = RegExp('_copilot_role_required').hasMatch(text) || e.isRoleDenied;
      return LawyerAiFailure(role ? LawyerAiFailureKind.role : LawyerAiFailureKind.other);
    }
    if (e.status == 404) return const LawyerAiFailure(LawyerAiFailureKind.notFound);
    if (e.status == 402) return const LawyerAiFailure(LawyerAiFailureKind.notEnabled);
    if (e.status == 429) return const LawyerAiFailure(LawyerAiFailureKind.rate);
    if (e.status == 422 && text.contains('ai_mode_invalid')) return const LawyerAiFailure(LawyerAiFailureKind.mode);
    if (e.status == 422 && text.contains('ai_action_content_required')) {
      return const LawyerAiFailure(LawyerAiFailureKind.content);
    }
    if (e.status >= 500) return const LawyerAiFailure(LawyerAiFailureKind.failed);
    return const LawyerAiFailure(LawyerAiFailureKind.other);
  }
}
