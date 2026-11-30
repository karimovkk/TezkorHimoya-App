import 'package:tezkor_himoya_app/core/network/api_error.dart';

import 'package:tezkor_himoya_app/features/profile/data/models/otp_delivery_method.dart';

/// Kod yuborish / tasdiqlashdagi xato turi. Matnni UI tanlaydi
/// (`codeIssueText`), logika faqat turini aytadi.
enum CodeIssueKind {
  /// 429: server matni yoki "juda ko'p urinish".
  rateLimited,

  /// 503: tanlangan kanal vaqtincha ishlamayapti (jim almashtirilmaydi).
  channelDown,

  /// 422: bu usulni tanlab bo'lmaydi.
  invalidMethod,

  /// 401: sessiya tugagan.
  sessionExpired,

  /// Internet yo'q yoki 502.
  offline,

  /// 400: kod noto'g'ri yoki muddati o'tgan.
  incorrect,

  /// 404: tasdiqlash so'rovi ishlatilgan yoki topilmadi — yangi kod kerak.
  notFound,

  /// Boshqa xato: server matni yoki umumiy matn.
  failed,

  /// Kodni qayta yuborib bo'lmadi.
  resendFailed,

  /// 2FA: amalni boshlab bo'lmadi.
  startFailed,

  /// 2FA: kod noto'g'ri yoki muddati o'tgan.
  verifyFailed,

  /// 2FA rol uchun majburiy (DELETE /auth/2fa → 403).
  mandatory,
}

class CodeIssue {
  const CodeIssue(this.kind, {this.error, this.method});

  final CodeIssueKind kind;

  /// Server matni uchun asl xato (bo'lsa).
  final ApiError? error;

  /// [CodeIssueKind.channelDown] — qaysi kanal ishlamayapti (bo'lsa).
  final OtpDeliveryMethod? method;
}

/// Internet yo'q yoki proksi 502 (web `isOffline`).
bool isOfflineError(ApiError e) => e.status == 0 || e.status == 502;
