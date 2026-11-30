import 'package:tezkor_himoya_app/core/network/json_read.dart';
import 'package:tezkor_himoya_app/features/auth/data/models/otp_channel.dart';

/// Yuborilgan tasdiqlash kodi haqidagi javob (kodning o'zi hech qachon
/// kelmaydi): `register/start`, `password/forgot` va login 2FA challenge'i.
///
/// Muddatlar xom holda saqlanadi; ekran muddati `OtpClock` da hisoblanadi.
///
/// Web manbasi: `normOtp`, `resendWaitOf`, `tgLink` (`law/lib/services/backend.ts`).
class OtpChallenge {
  const OtpChallenge({
    required this.verificationId,
    required this.phone,
    required this.message,
    required this.resendAfterSec,
    required this.telegramBotLink,
    this.deliveryMethod,
    this.serverExpiresAt,
    this.expiresInSec,
    this.resendAvailableAt,
  });

  /// Bir martalik ID. Yangi kod eskisini bekor qiladi — har doim eng
  /// yangisi ishlatiladi va muvaffaqiyat/muddat tugashidan keyin tashlanadi.
  final String verificationId;
  final String phone;

  /// Server matni (o'zbekcha).
  final String message;

  /// Kod qaysi kanal orqali ketdi (null — server aytmadi).
  final OtpChannel? deliveryMethod;
  final DateTime? serverExpiresAt;
  final int? expiresInSec;

  /// Server aytgan qayta yuborish kutishi, soniya (0 — aytilmagan; ko'pi bilan 3600).
  final int resendAfterSec;
  final DateTime? resendAvailableAt;

  /// Telegram bot havolasi: faqat `https://` yoki `tg://`, bo'lmasa ''.
  final String telegramBotLink;

  /// Muddat haqida server biror narsa aytdimi.
  bool get hasServerExpiry => serverExpiresAt != null || expiresInSec != null;

  /// ID `verification_id | verificationId | challenge_id` nomi bilan
  /// top-level'da yoki `verification`, `data`, `detail` ichida keladi.
  factory OtpChallenge.fromJson(Map<String, dynamic> src) {
    Object? idOf(Map<String, dynamic> x) => x['verification_id'] ?? x['verificationId'] ?? x['challenge_id'];
    final d = [src, dict(src['verification']), dict(src['data']), dict(src['detail'])]
        .firstWhere((x) => idOf(x) != null, orElse: () => src);
    final expiresIn = numOrNull(pick(d, const ['expires_in', 'expires_in_seconds', 'ttl_seconds']));
    final resendIn = numOrNull(pick(d, const ['resend_after', 'resend_in', 'resend_after_seconds', 'resend_available_in']));
    String? text(Object? v) => v is String ? v : null;
    return OtpChallenge(
      verificationId: str(idOf(d)).trim(),
      phone: str(pick(d, const ['phone']) ?? src['phone']).trim(),
      message: text(d['message']) ?? text(src['message']) ?? '',
      deliveryMethod: OtpChannel.parse(pick(d, const ['delivery_method']) ?? src['delivery_method'] ?? d['method']),
      serverExpiresAt: dateOf(pick(d, const ['expires_at', 'expiresAt'])),
      expiresInSec: expiresIn != null && expiresIn > 0 ? expiresIn.ceil() : null,
      resendAfterSec: resendIn != null && resendIn > 0 ? (resendIn.ceil() > 3600 ? 3600 : resendIn.ceil()) : 0,
      resendAvailableAt: dateOf(pick(d, const ['resend_available_at', 'next_resend_at'])),
      telegramBotLink: _telegramLink(src),
    );
  }

  /// Faqat xavfsiz sxemalar havolaga aylanadi.
  static String _telegramLink(Map<String, dynamic> j) {
    final s = str(pick(j, const ['telegram_bot_link', 'telegram_link', 'telegram_url', 'bot_link'])).trim();
    return RegExp(r'^(https:|tg:)//', caseSensitive: false).hasMatch(s) ? s : '';
  }

  /// Muvaffaqiyat yoki muddat tugagach: ID tashlanadi (bir martalik).
  OtpChallenge withoutId() => OtpChallenge(
        verificationId: '',
        phone: phone,
        message: message,
        resendAfterSec: resendAfterSec,
        telegramBotLink: telegramBotLink,
        deliveryMethod: deliveryMethod,
        serverExpiresAt: serverExpiresAt,
        expiresInSec: expiresInSec,
        resendAvailableAt: resendAvailableAt,
      );
}
