/// Tasdiqlash kodi yuboriladigan kanal. Foydalanuvchi tanlaydi va u
/// hisobida saqlanadi; backend standarti — `telegram_bot`.
///
/// Web manbasi: `law/lib/otpDelivery.ts`.
enum OtpChannel {
  telegramBot('telegram_bot'),
  sms('sms'),
  telegramGateway('telegram_gateway');

  const OtpChannel(this.wire);

  /// Backenddagi qiymat.
  final String wire;

  /// Backend standarti (ilova so'rovda kanal yubormasa).
  static const fallback = OtpChannel.telegramBot;

  /// Ro'yxatdan o'tishda tanlash uchun ko'rsatiladigan kanallar (2026-11-16,
  /// foydalanuvchi: "Tezkor Himoya Telegram boti"ni olib tashla). Birinchisi —
  /// boshlang'ich tanlov.
  static const offered = [OtpChannel.telegramGateway, OtpChannel.sms];

  /// Boshlang'ich tanlov.
  static const preferred = OtpChannel.telegramGateway;

  /// Backend qiymati → kanal: aniq nom, keyin `gateway`, `telegram`,
  /// `sms`/`eskiz` so'zlari bo'yicha. Hech biri bo'lmasa — null
  /// (masalan TOTP yoki noma'lum qiymat).
  static OtpChannel? parse(Object? v) {
    final s = v is String ? v.trim().toLowerCase() : '';
    if (s.isEmpty) return null;
    for (final c in values) {
      if (c.wire == s) return c;
    }
    if (s.contains('gateway')) return OtpChannel.telegramGateway;
    if (s.contains('telegram')) return OtpChannel.telegramBot;
    if (RegExp('sms|eskiz').hasMatch(s)) return OtpChannel.sms;
    return null;
  }
}
