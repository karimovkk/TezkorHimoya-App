import 'dart:io';

import 'package:smart_auth/smart_auth.dart';

/// Android'da kirish va ro'yxatdan o'tishni tezlashtirish (2026-11-20,
/// foydalanuvchi talabi):
/// - telefon maydoni birinchi bosilganda SIM raqamlari taklif qilinadi —
///   Google Phone Number Hint ([phoneHint]; ruxsat kerak emas);
/// - kod maydoni ochiq turganda SMS'dagi kod o'qiladi — SMS User Consent API
///   ([waitSms]): har xabar uchun tizim oynasi ruxsat so'raydi, `READ_SMS`
///   ruxsati kerak emas, backend SMS matniga hech narsa qo'shmaydi.
///
/// iOS'da buni tizimning o'zi qiladi (klaviatura ustidagi taklif —
/// `AutofillHints.oneTimeCode` / `telephoneNumberNational`), shuning uchun
/// [supported] faqat Android'da `true`.
///
/// XAVFSIZLIK: SMS matni va kod saqlanmaydi, log qilinmaydi.
abstract class AndroidAutofill {
  const AndroidAutofill();

  /// Ilova bo'ylab bitta. Testlarda almashtiriladi (keyin qaytariladi);
  /// widget testlarida (`FLUTTER_TEST`) o'chiq.
  static AndroidAutofill instance = const _SmartAuthAutofill();

  bool get supported;

  /// SIM raqami — 9 ta raqam (`901234567`). `null`: bekor qilindi, raqam
  /// yo'q, O'zbekiston raqami emas yoki Google Play xizmatlari yo'q.
  Future<String?> phoneHint();

  /// Keyingi SMS (foydalanuvchi ruxsat bergandan keyin). Bir vaqtda faqat
  /// bitta kutish: yangisi eskisini bekor qiladi ([SmsWait.canceled]).
  Future<SmsWait> waitSms();

  /// Kutishni to'xtatadi — kutayotgan [waitSms] bekor bo'lib tugaydi.
  Future<void> stopSms();
}

/// [AndroidAutofill.waitSms] natijasi.
class SmsWait {
  /// Foydalanuvchi o'qishga ruxsat bergan SMS matni.
  const SmsWait.message(String this.text) : canceled = false;

  /// Rad etildi yoki boshqa kutish/to'xtatish bekor qildi.
  const SmsWait.canceled() : text = null, canceled = true;

  /// Xato yoki 5 daqiqalik kutish tugadi.
  const SmsWait.failed() : text = null, canceled = false;

  final String? text;
  final bool canceled;
}

/// SIM raqami (E.164, `+998901234567`) → `901234567`. Boshqa davlat
/// raqami — `null` (maydon faqat O'zbekiston raqamini qabul qiladi).
String? simPhoneDigits(String? e164) {
  if (e164 == null) return null;
  final d = e164.replaceAll(RegExp(r'\D'), '');
  return d.length == 12 && d.startsWith('998') ? d.substring(3) : null;
}

/// SMS'dagi aynan [length] xonali birinchi kod (uzunroq raqam qismi emas).
String? smsCodeIn(String text, int length) => RegExp('(?<!\\d)\\d{$length}(?!\\d)').firstMatch(text)?.group(0);

class _SmartAuthAutofill extends AndroidAutofill {
  const _SmartAuthAutofill();

  @override
  bool get supported => Platform.isAndroid && !Platform.environment.containsKey('FLUTTER_TEST');

  @override
  Future<String?> phoneHint() async {
    if (!supported) return null;
    final r = await SmartAuth.instance.requestPhoneNumberHint();
    return r.isSuccess ? simPhoneDigits(r.data) : null;
  }

  @override
  Future<SmsWait> waitSms() async {
    if (!supported) return const SmsWait.failed();
    final r = await SmartAuth.instance.getSmsWithUserConsentApi();
    final sms = r.data?.sms;
    if (r.isSuccess && sms != null) return SmsWait.message(sms);
    return r.isCanceled ? const SmsWait.canceled() : const SmsWait.failed();
  }

  @override
  Future<void> stopSms() async {
    if (!supported) return;
    await SmartAuth.instance.removeUserConsentApiListener();
  }
}
