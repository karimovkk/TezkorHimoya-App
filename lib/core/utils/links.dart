import 'package:url_launcher/url_launcher.dart';

import 'package:tezkor_himoya_app/core/security/app_lock_trip.dart';

/// Tashqi havolalarni xavfsiz ochish. Faqat ruxsat etilgan sxemalar:
/// veb-havolalar — `https://`; Telegram — `https://` yoki `tg://`;
/// TOTP — `otpauth://`.
abstract final class Links {
  static bool isHttps(String url) => Uri.tryParse(url.trim())?.scheme.toLowerCase() == 'https';

  static bool isTelegram(String url) {
    final s = Uri.tryParse(url.trim())?.scheme.toLowerCase();
    return s == 'https' || s == 'tg';
  }

  /// Hujjat va boshqa veb-havolalar (faqat https).
  static Future<bool> openHttps(String url) async {
    if (!isHttps(url)) return false;
    return _open(url);
  }

  /// Telegram bot havolasi (`https://t.me/...` yoki `tg://...`).
  static Future<bool> openTelegram(String url) async {
    if (!isTelegram(url)) return false;
    return _open(url);
  }

  /// Authenticator ilovasi uchun `otpauth://` havola.
  static Future<bool> openOtpAuth(String url) async {
    if (Uri.tryParse(url.trim())?.scheme.toLowerCase() != 'otpauth') return false;
    return _open(url);
  }

  /// Telefon raqamiga qo'ng'iroq (`tel:`), masalan qo'llab-quvvatlash.
  static Future<bool> call(String phone) => _open('tel:${phone.replaceAll(RegExp(r'[^\d+]'), '')}');

  /// Ilova qulfi turganda hech narsa ochilmaydi (`false`).
  static Future<bool> _open(String url) async {
    if (AppLockTrip.blocking) return false;
    AppLockTrip.expectReturn();
    try {
      return await launchUrl(Uri.parse(url.trim()), mode: LaunchMode.externalApplication);
    } catch (_) {
      return false;
    }
  }
}
