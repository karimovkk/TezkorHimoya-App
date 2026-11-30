import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/config/env.dart';

/// Native javobi: `setSecure` natijasi.
@immutable
class ScreenPrivacyReply {
  const ScreenPrivacyReply({required this.secure, required this.layer, required this.captured});

  /// Javob tushunarsiz (bo'sh yoki boshqa shakl) — himoya tasdiqlanmagan.
  factory ScreenPrivacyReply.fromNative(Object? raw) {
    if (raw is! Map) return const ScreenPrivacyReply(secure: false, layer: false, captured: false);
    bool flag(String key) => raw[key] == true;
    return ScreenPrivacyReply(secure: flag('secure'), layer: flag('layer'), captured: flag('captured'));
  }

  /// Himoya hozir yoqilgan (Android — `FLAG_SECURE`, iOS — himoyalangan konteyner).
  final bool secure;

  /// Himoya o'rnatila oldi (Android — oyna bor, iOS — himoyalangan konteyner topildi).
  final bool layer;

  /// Ekran yozilmoqda yoki boshqa ekranga uzatilmoqda (faqat iOS).
  final bool captured;
}

/// Ekran himoyasining native qismi — kanal `tezkor/screen_privacy`
/// (Android `privacy/ScreenPrivacyPlugin.kt` — `FLAG_SECURE`; iOS
/// `ios/Runner/ScreenPrivacyBridge.swift` — Flutter ko'rinishi himoyalangan
/// konteynerga (yashirin parol maydonining ichki ko'rinishi) ko'chiriladi).
///
/// Dart → native: `setSecure {on}` → `{secure, layer, captured}`.
/// Native → Dart (iOS): `captured {captured}` — ekran yozuvi yoki uzatish
/// boshlandi/to'xtadi; `screenshot` — ekran rasmi olindi (rasmda matn yo'q,
/// xabar keyin keladi); `secure {secure}` — himoya o'z-o'zidan yo'qoldi yoki
/// qaytdi (masalan, tizim Flutter ko'rinishini qayta joylaganda).
///
/// Xatolar ([PlatformException], [MissingPluginException]) chaqiruvchiga
/// o'tkaziladi — qaror `ScreenPrivacyController` da (yopiq holatda qolish).
class ScreenPrivacyChannel {
  ScreenPrivacyChannel({MethodChannel? channel, bool? enabled})
    : _channel = channel ?? const MethodChannel('tezkor/screen_privacy'),
      enabled = enabled ?? _platformDefault;

  /// Faqat iOS va Android ilovasida (widget testlarida — o'chiq). Debug va
  /// profile'da `--dart-define=SCREEN_PRIVACY=false` bilan o'chiriladi
  /// (dizayn sayohatlari); release'da doim yoqiq.
  static bool get _platformDefault =>
      !kIsWeb &&
      (Platform.isIOS || Platform.isAndroid) &&
      !Platform.environment.containsKey('FLUTTER_TEST') &&
      (kReleaseMode || Env.screenPrivacy);

  final MethodChannel _channel;

  /// Native himoya ishlaydimi. false — himoya yo'q, matn odatdagidek ko'rinadi.
  final bool enabled;

  Future<ScreenPrivacyReply> setSecure(bool on) async =>
      ScreenPrivacyReply.fromNative(await _channel.invokeMethod<Object?>('setSecure', {'on': on}));

  /// Native hodisalarini tinglash (bitta tinglovchi).
  void listen({
    required void Function(bool captured) onCaptured,
    required void Function() onScreenshot,
    required void Function(bool secure) onSecure,
  }) {
    if (!enabled) return;
    _channel.setMethodCallHandler((call) async {
      final args = call.arguments;
      bool flag(String key) => args is Map && args[key] == true;
      switch (call.method) {
        case 'captured':
          onCaptured(flag('captured'));
        case 'screenshot':
          onScreenshot();
        case 'secure':
          onSecure(flag('secure'));
      }
    });
  }

  void stopListening() {
    if (enabled) _channel.setMethodCallHandler(null);
  }
}

final screenPrivacyChannelProvider = Provider<ScreenPrivacyChannel>((ref) => ScreenPrivacyChannel());
