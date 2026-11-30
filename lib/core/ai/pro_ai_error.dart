import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';

/// Advokat/yurist AI yordamchilari xatolari (MD 2026-11-26 §4–5, umumiy ro'yxat): chatdagi javob variantlari
/// va mijozga savollar. Variant yoki savol hech qachon ilovaning o'zida "to'qilmaydi" — xato bo'lsa
/// sababi va (mumkin bo'lsa) "Qayta urinish".
enum ProAiError {
  /// 402 — imkoniyat hisobda yoqilmagan (neytral matn, amal yo'q).
  unavailable,

  /// 403 `professional_approval_required` (yoki boshqa 403).
  approval,

  /// 409 `chat_read_only` — chat yakunlangan.
  readOnly,

  /// 404 `message_not_found`, 409 `message_unavailable` — tanlangan xabar uchun bo'lmaydi.
  message,

  /// 404 `order_not_found`.
  order,

  /// 422 (`unsupported_language`, `service_and_problem_required`) — ilova tomoni; qayta urinish foydasiz.
  invalid,

  /// Internet yo'q.
  offline,

  /// 502/503, javob bo'sh va boshqalar — qayta urinish.
  failed;

  bool get retryable => this == offline || this == failed;

  static ProAiError of(Object e) {
    if (e is! ApiError) return ProAiError.failed;
    if (e.isNetwork) return ProAiError.offline;
    final code = e.code ?? '';
    return switch (e.status) {
      402 => ProAiError.unavailable,
      403 => ProAiError.approval,
      404 when code == 'order_not_found' => ProAiError.order,
      404 => ProAiError.message,
      409 when code == 'chat_read_only' => ProAiError.readOnly,
      409 => ProAiError.message,
      422 => ProAiError.invalid,
      _ => ProAiError.failed,
    };
  }

  String text(AppLocalizations l) => switch (this) {
    ProAiError.unavailable => l.commonFeatureUnavailable,
    ProAiError.approval => l.commonProAiApproval,
    ProAiError.readOnly => l.commonProAiReadOnly,
    ProAiError.message => l.commonProAiMessage,
    ProAiError.order => l.commonProAiOrder,
    ProAiError.invalid => l.commonProAiInvalid,
    ProAiError.offline => l.commonOffline,
    ProAiError.failed => l.commonProAiFailed,
  };
}
