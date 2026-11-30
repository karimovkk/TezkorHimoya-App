import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Qisqa qo'ng'iroq ohangi (`tone {kind}`).
enum CallTone {
  /// Kimdir qo'ng'iroqqa qo'shildi (ko'tariluvchi).
  join('join'),

  /// Kimdir chiqib ketdi (tushuvchi).
  leave('leave'),

  /// Qo'ng'iroq tugadi (uch nota pastga).
  end('end'),

  /// Yangi buyurtma (yorqin, ikki marta).
  newOrder('newOrder'),

  /// Ogohlantirish (880 Hz × 2): vaqt tugayapti, qo'ng'iroq paytida ikkinchi
  /// qo'ng'iroq.
  warning('warning');

  const CallTone(this.wire);

  /// Kanaldagi nomi.
  final String wire;
}

/// Tebranish naqshi (`vibrate {pattern}`).
enum CallVibration {
  /// Jiringlash: 1 s tebranish / 1 s tanaffus, to'xtatilguncha (75 s zaxira).
  ring,

  /// Qisqa ikki marta.
  alert,

  /// To'xtatish.
  stop,
}

/// Qo'ng'iroq ohanglari va tebranish — kanal `tezkor/call_tones`.
///
/// Native qismi: Android `calls/CallTonesPlugin.kt` (jiringlash — telefonning
/// o'z qo'ng'iroq ohangi, jim / tebranish / "Bezovta qilmang" rejimlariga
/// bo'ysunadi; kiruvchi qo'ng'iroq bildirishnomasi o'zi jiringlab turganda
/// ilova ichidagi ohang jim), iOS `ios/Runner/CallTonesBridge.swift`
/// (jiringlash — tizimnikiga o'xshash ohang, "Qo'ng'iroq ohangi" balandligida
/// va jim tugmasiga bo'ysunib). Ohanglar `tool/call_tones.dart` bilan yasaladi.
///
/// Dart → native (javob doim bool: true — bajarildi, jim rejim tufayli
/// ovozsiz bo'lsa ham):
/// - `ringtone {on}` — kiruvchi qo'ng'iroq jiringlashi;
/// - `ringback {on}` — chaqiruvchiga gudok (425 Hz, qo'ng'iroq ovoz yo'lida);
/// - `tone {kind: join|leave|end|newOrder|warning}` — qisqa ohang;
/// - `vibrate {pattern: ring|alert|stop}`;
/// - `stopAll` — hammasi to'xtaydi (Android'da kiruvchi qo'ng'iroq
///   bildirishnomasi ham yopiladi).
///
/// Native → Dart hodisasi yo'q. Xatolar ([PlatformException],
/// [MissingPluginException]) yutiladi — qo'ng'iroq ohangsiz ham ishlaydi.
/// Widget testlarida (`FLUTTER_TEST`) va boshqa platformalarda hammasi jim
/// ([enabled] = false).
class CallTones {
  CallTones({MethodChannel? channel, bool? enabled})
    : _channel = channel ?? const MethodChannel(channelName),
      enabled = enabled ?? _platformDefault;

  static const channelName = 'tezkor/call_tones';

  static bool get _platformDefault =>
      !kIsWeb && (Platform.isIOS || Platform.isAndroid) && !Platform.environment.containsKey('FLUTTER_TEST');

  final MethodChannel _channel;

  /// Native qism ishlaydimi (iOS/Android ilovasi, test emas).
  final bool enabled;

  /// Kiruvchi qo'ng'iroq jiringlashi.
  Future<bool> ringtone(bool on) => _invoke('ringtone', {'on': on});

  /// Chaqiruvchiga gudok (javob kutilmoqda).
  Future<bool> ringback(bool on) => _invoke('ringback', {'on': on});

  /// Qisqa ohang.
  Future<bool> tone(CallTone kind) => _invoke('tone', {'kind': kind.wire});

  /// Tebranish.
  Future<bool> vibrate(CallVibration pattern) => _invoke('vibrate', {'pattern': pattern.name});

  /// Hamma ohang va tebranish darhol to'xtaydi (qabul, rad, jiringlash tugadi).
  Future<bool> stopAll() => _invoke('stopAll');

  Future<bool> _invoke(String method, [Map<String, Object?>? args]) async {
    if (!enabled) return false;
    try {
      final r = await _channel.invokeMethod<Object?>(method, args);
      return r != false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }
}

/// Ilova bo'ylab bitta.
final callTonesProvider = Provider<CallTones>((ref) => CallTones());
