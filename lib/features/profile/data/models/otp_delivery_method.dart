/// Tasdiqlash kodi qayerga yuboriladi (foydalanuvchi bo'yicha saqlanadi).
/// Backend standarti — `telegram_bot`.
///
/// Web: `law/lib/otpDelivery.ts`.
enum OtpDeliveryMethod {
  telegramBot('telegram_bot'),
  sms('sms'),
  telegramGateway('telegram_gateway');

  const OtpDeliveryMethod(this.wire);

  /// Backendga yuboriladigan qiymat.
  final String wire;

  static const fallback = OtpDeliveryMethod.telegramBot;

  /// Backend qiymati → usul; hech biriga mos kelmasa null.
  /// `gateway` → telegram_gateway, `telegram` → telegram_bot, `sms`/`eskiz` → sms.
  static OtpDeliveryMethod? parse(Object? v) {
    final s = v is String ? v.trim().toLowerCase() : '';
    if (s.isEmpty) return null;
    for (final m in values) {
      if (m.wire == s) return m;
    }
    if (s.contains('gateway')) return OtpDeliveryMethod.telegramGateway;
    if (s.contains('telegram')) return OtpDeliveryMethod.telegramBot;
    if (s.contains('sms') || s.contains('eskiz')) return OtpDeliveryMethod.sms;
    return null;
  }
}
