import 'package:flutter/foundation.dart';
import 'package:pinput/pinput.dart';

import 'android_autofill.dart';

/// Kod maydoni (`OtpField` → pinput) uchun SMS'dagi kodni o'qish (Android).
///
/// Maydon ochiq turguncha tinglaydi: kod kelsa, pinput uni yozadi va
/// `onCompleted` ni o'zi chaqiradi, keyin qayta yuborilgan kod uchun yana
/// tinglaydi. Foydalanuvchi o'qishga ruxsat bermasa (boshqa SMS bo'lishi
/// mumkin) yoki 5 daqiqalik kutish tugasa ham yana tinglaydi.
///
/// To'xtaydi:
/// - maydon yopilganda ([dispose]);
/// - boshqa kod maydoni tinglashni o'ziga olganda — bir vaqtda faqat bitta
///   kutish bo'ladi, aks holda ikki maydon bir-birini bekor qilib cheksiz
///   aylanardi;
/// - kutish kodsiz va juda tez ([minWait]) tugasa — Google Play xizmatlari
///   yo'q va h.k. (inson bunchalik tez rad eta olmaydi).
class SmsCodeRetriever implements SmsRetriever {
  SmsCodeRetriever({this.length = 6, AndroidAutofill? source, DateTime Function()? now})
    : _source = source ?? AndroidAutofill.instance,
      _now = now ?? DateTime.now;

  final int length;
  final AndroidAutofill _source;
  final DateTime Function() _now;

  static const minWait = Duration(seconds: 2);

  /// Hozir tinglayotgan maydon.
  static SmsCodeRetriever? _owner;

  @visibleForTesting
  static void debugReset() => _owner = null;

  bool _active = true;

  @override
  bool get listenForMultipleSms => _active;

  @override
  Future<String?> getSmsCode() async {
    if (!_active) return null;
    _owner = this;
    final started = _now();
    final r = await _source.waitSms();
    if (!_active) return null;
    final text = r.text;
    if (text != null) return smsCodeIn(text, length);
    if (!identical(_owner, this) || _now().difference(started) < minWait) _stop();
    return null;
  }

  @override
  Future<void> dispose() async {
    final owner = identical(_owner, this);
    _stop();
    // Boshqa maydonning kutishini bekor qilmaslik uchun — faqat o'zinikini.
    if (owner) await _source.stopSms();
  }

  void _stop() {
    _active = false;
    if (identical(_owner, this)) _owner = null;
  }
}
