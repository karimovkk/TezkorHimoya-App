import 'package:tezkor_himoya_app/core/network/json_read.dart';

import 'package:tezkor_himoya_app/features/profile/data/models/otp_delivery_method.dart';

/// Yuborilgan bir martalik kod: `POST /auth/2fa/start` va
/// `POST /auth/otp-delivery/change/start` javobi. Kodning o'zi hech qachon
/// kelmaydi. Yangi kod eskisini bekor qiladi — har doim eng yangi
/// [verificationId] ishlatiladi (u bir martalik, faqat xotirada turadi).
///
/// Web: `normOtp`, `resendWaitOf`, `tgLink` (`law/lib/services/backend.ts`).
class OtpChallenge {
  const OtpChallenge({
    required this.verificationId,
    required this.phone,
    required this.serverExpiresAt,
    required this.expiresInSec,
    required this.message,
    required this.deliveryMethod,
    required this.resendAfterSec,
    required this.resendAvailableAt,
    required this.telegramBotLink,
  });

  /// '' — server challenge bermadi (ekran xato ko'rsatadi).
  final String verificationId;
  final String phone;

  /// Server muddati (`expires_at`); ishlatishda `otpExpiry()` cheklaydi.
  final DateTime? serverExpiresAt;

  /// `expires_in` | `expires_in_seconds` | `ttl_seconds`.
  final int? expiresInSec;
  final String message;

  /// Server qaysi kanal orqali yuborganini aytgan bo'lsa.
  final OtpDeliveryMethod? deliveryMethod;

  /// Server aytgan qayta yuborish kutishi, soniya (1..3600) yoki null.
  final int? resendAfterSec;
  final DateTime? resendAvailableAt;

  /// Botni hali ishga tushirmagan foydalanuvchi uchun Telegram havolasi
  /// (faqat `https://` yoki `tg://`), bo'lmasa ''.
  final String telegramBotLink;

  static const _idKeys = ['verification_id', 'verificationId', 'challenge_id'];
  static final _safeLink = RegExp(r'^(https:|tg:)//', caseSensitive: false);

  factory OtpChallenge.fromJson(Object? body) {
    final src = dict(body);
    final d = [src, dict(src['verification']), dict(src['data']), dict(src['detail'])]
        .firstWhere((x) => pick(x, _idKeys) != null, orElse: () => src);

    final resendSec = numOf(pick(d, const ['resend_after', 'resend_in', 'resend_after_seconds', 'resend_available_in']));
    final link = str(pick(src, const ['telegram_bot_link', 'telegram_link', 'telegram_url', 'bot_link'])).trim();
    final message = [d['message'], src['message']].whereType<String>().firstOrNull ?? '';

    return OtpChallenge(
      verificationId: str(pick(d, _idKeys)).trim(),
      phone: str(pick(d, const ['phone']) ?? pick(src, const ['phone'])).trim(),
      serverExpiresAt: dateOf(pick(d, const ['expires_at', 'expiresAt'])),
      expiresInSec: intOrNull(pick(d, const ['expires_in', 'expires_in_seconds', 'ttl_seconds'])),
      message: message.trim(),
      deliveryMethod: OtpDeliveryMethod.parse(d['delivery_method'] ?? src['delivery_method'] ?? d['method']),
      resendAfterSec: resendSec > 0 ? resendSec.ceil().clamp(1, 3600) : null,
      resendAvailableAt: dateOf(pick(d, const ['resend_available_at', 'next_resend_at'])),
      telegramBotLink: _safeLink.hasMatch(link) ? link : '',
    );
  }
}
