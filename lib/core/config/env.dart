import 'dart:io' show Platform;

/// Ilova sozlamalari. Qiymatlar `--dart-define` orqali beriladi.
///
/// ```bash
/// flutter run --dart-define=API_BASE=https://<backend> --dart-define=WS_BASE=wss://<backend>
/// ```
///
/// Berilmasa, web loyiha ishlatadigan production backend olinadi
/// (`law/app/api/backend/[...path]/route.ts`). Test (staging) manzili hali
/// ma'lum emas, real ma'lumot bilan ehtiyot bo'ling.
abstract final class Env {
  /// REST manzili. Backend yo'llari ildizda turadi: `$apiBase/auth/login`.
  static const apiBase = String.fromEnvironment('API_BASE', defaultValue: 'https://lexgo.api.cognilabs.org');

  static const _wsBase = String.fromEnvironment('WS_BASE');

  /// WebSocket manzili. Berilmasa `apiBase` dan olinadi (https → wss).
  static String get wsBase {
    final raw = _wsBase.isNotEmpty ? _wsBase : apiBase;
    return raw.replaceAll(RegExp(r'/+$'), '').replaceFirst(RegExp('^http', caseSensitive: false), 'ws');
  }

  /// LiveKit server manzili (qo'ng'iroq javobida `url` kelmasa ishlatiladi).
  static const livekitUrl = String.fromEnvironment(
    'LIVEKIT_URL',
    defaultValue: 'wss://lexgo.api.cognilabs.org/livekit',
  );

  /// Veb-sayt: xodimlar uchun "saytdan foydalaning" ekrani, xizmatni ulashish,
  /// OneID/MyID sahifasi va taklif havolasi zaxirasi. 2026-11-21 (BACKEND §8)
  /// dan `tezkorhimoya.uz` (`lexgo.uz` ishlamaydi; `tezkorhimoya.uz` →
  /// `www` → `/uz/...` yo'naltiradi). API manzili hozircha eski.
  static const webBase = String.fromEnvironment('WEB_BASE', defaultValue: 'https://tezkorhimoya.uz');

  /// Bosh sahifa tanishtiruvi (maskot va ko'rsatkichlar). Dizayn sayohatlari
  /// uni o'chiradi (`tool/design_tour.sh`: `HOME_TOUR=false`, o'z sayohati — true).
  static const homeTour = bool.fromEnvironment('HOME_TOUR', defaultValue: true);

  /// Hujjat namunasini ekran rasmi va yozuvdan himoya qilish. Faqat debug va
  /// profile'da o'chiriladi (`--dart-define=SCREEN_PRIVACY=false` — dizayn
  /// sayohatlari); release'da bu qiymat hisobga olinmaydi, himoya doim yoqiq.
  static const screenPrivacy = bool.fromEnvironment('SCREEN_PRIVACY', defaultValue: true);

  static const appVersion = '1.0.0';

  /// Tezkor Himoya qo'ng'iroq markazi (ishonch telefoni): shoshilinch yordam
  /// sahifasida ko'rsatiladi va `Links.call` bilan teriladi.
  /// Web: `law/lib/contact.ts` (`HOTLINE`).
  static const hotline = '+998 78 777 00 00';

  /// Backend `/auth/sessions` dagi qurilma nomini User-Agent'dan oladi.
  ///
  /// Ilovaning o'zi "LexGo" yubormaydi (Dio so'rovlari shu sarlavha bilan;
  /// iOS `CFBundleName` — "Tezkor Himoya"). Backend so'ragan qurilma yorlig'i
  /// `Tezkor Himoya - <model>` qaysi kirishdan o'qilishi noma'lum (UA,
  /// sarlavha yoki body maydoni — backend savoli 13): javobgacha format
  /// o'zgartirilmaydi.
  static String get userAgent {
    final os = Platform.isIOS
        ? 'iOS'
        : Platform.isAndroid
        ? 'Android'
        : Platform.operatingSystem;
    final version = Platform.operatingSystemVersion.replaceAll(RegExp(r'[^\x20-\x7E]'), '').trim();
    return 'TezkorHimoya/$appVersion ($os $version) Mobile';
  }
}
