import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/features/auth/data/models/otp_channel.dart';

/// Auth oqimlarida xatolarni ajratish.
extension AuthErrorKinds on ApiError {
  /// Serverga yetib bo'lmadi: tarmoq yoki proxy (502/504). Kod saqlanadi.
  bool get unreachable => isNetwork || status == 502 || status == 504;
}

/// Auth amali natijasi turi (ekran matnni shunga qarab tanlaydi).
enum AuthFeedbackKind {
  /// Telefon yoki parol noto'g'ri (400/401/404).
  wrongCredentials,

  /// 429: blok yoki qayta yuborish kutishi (server matni bo'lsa o'sha).
  rateLimited,

  /// 503: tanlangan kanal (Telegram/SMS) vaqtincha ishlamayapti.
  channelUnavailable,

  /// Serverga yetib bo'lmadi (0, 502, 504) — kiritilgan kod saqlanadi.
  offline,

  /// Boshqa 5xx.
  serverError,

  /// Challenge keldi, lekin `verification_id` yo'q.
  noChallenge,

  /// Noto'g'ri kod.
  wrongCode,

  /// Kod muddati tugadi yoki yangisi bilan almashtirildi (410).
  codeExpired,

  /// Authenticator challenge'i tugadi — qaytadan kirish kerak.
  totpExpired,

  /// Yangi kod yuborildi (xato emas).
  resent,
  resendFailed,

  /// 409: bu raqam allaqachon ro'yxatdan o'tgan.
  phoneExists,
  startFailed,
  resetFailed,

  /// 422: maydon xatolari ([AuthFeedback.error] dan `fieldErrorsOf`).
  validation,

  /// Boshqa xato: [AuthFeedback.error] `errorText` bilan ko'rsatiladi.
  other,
}

/// Ekranga beriladigan natija.
class AuthFeedback {
  const AuthFeedback(this.kind, {this.error, this.serverText = '', this.channel, this.clearCode = false});

  final AuthFeedbackKind kind;

  /// Asl xato (`errorText` / `fieldErrorsOf` uchun).
  final Object? error;

  /// Server matni (o'zbekcha; ru/en da `localizeServerText`).
  final String serverText;

  /// [AuthFeedbackKind.channelUnavailable] uchun ishlamayotgan kanal.
  final OtpChannel? channel;

  /// Kiritilgan kodni tozalash kerak (server uni rad etdi).
  final bool clearCode;

  bool get isError => kind != AuthFeedbackKind.resent;
}
