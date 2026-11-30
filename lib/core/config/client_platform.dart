import 'dart:io' show Platform;

import 'package:flutter/foundation.dart' show kIsWeb, visibleForTesting;

/// Ilova qaysi platformada ishlayapti: `'ios'`, `'android'` yoki null
/// (testlarda, veb va boshqa tizimlarda).
String? clientPlatformName() {
  final forced = ClientPlatform.debugPlatformOverride;
  if (forced != null) return forced.isEmpty ? null : forced;
  if (kIsWeb || Platform.environment.containsKey('FLUTTER_TEST')) return null;
  if (Platform.isIOS) return 'ios';
  if (Platform.isAndroid) return 'android';
  return null;
}

/// `X-Client-Platform` sarlavhasi (backend 2026-11-21, MOBILE §0.7 va §7.5).
///
/// Backend qo'ng'iroqqa qo'shilishda (`GET …/join-token`, `POST …/join`)
/// shu sarlavhaga qarab mijozni "ilovadagi" yoki "veb-saytdagi" deb biladi.
/// Ilovadagi mijoz yozib olishga `POST …/recording-consent` orqali rozilik
/// bermaguncha advokatning `recording/start` so'rovi
/// `409 recording_consent_required` oladi.
///
/// HOZIRCHA O'CHIQ ([headerEnabled]). Sabab: rozilik so'rovining tanasi
/// hujjatlanmagan (backend savoli 1). Sarlavha yuborilsa, ilovadagi mijoz
/// rozilik bera olmaydi va advokat yozuvni boshlay olmaydi. Sarlavha va
/// rozilik so'rovi bitta o'zgarishda yoqiladi (egasi qarori 7): faqat
/// [headerEnabled] `true` qilinadi.
///
/// Sarlavha [ApiClient] ning umumiy sozlamasida turadi: hamma join-token va
/// join so'rovlari (va keyin qo'shiladiganlari ham) uni o'zi oladi.
abstract final class ClientPlatform {
  /// Sarlavha nomi.
  static const header = 'X-Client-Platform';

  /// Yoqish — shu bitta qiymat (egasi qarori 7, backend savoli 1).
  static const headerEnabled = false;

  /// Testlar uchun: yoqilganlikni almashtirish (null — [headerEnabled]).
  @visibleForTesting
  static bool? debugEnabledOverride;

  /// Testlar uchun: platforma (`'ios'`, `'android'`; `''` — platforma yo'q).
  @visibleForTesting
  static String? debugPlatformOverride;

  /// Sarlavha hozir yuboriladimi.
  static bool get enabled => debugEnabledOverride ?? headerEnabled;

  /// So'rovlarga qo'shiladigan sarlavhalar: yoqilgan va platforma iOS yoki
  /// Android bo'lsa — `{X-Client-Platform: ios|android}`, aks holda bo'sh.
  static Map<String, String> headers() {
    if (!enabled) return const {};
    final name = clientPlatformName();
    return name == 'ios' || name == 'android' ? {header: name!} : const {};
  }
}
