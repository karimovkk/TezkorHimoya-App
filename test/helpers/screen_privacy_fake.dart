import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:tezkor_himoya_app/core/platform/screen_privacy_channel.dart';

/// Ekran himoyasining soxta native qismi (kanal [channel]): `setSecure`
/// chaqiruvlarini yozib boradi, javobi sozlanadi, native → Dart hodisalarini
/// yuboradi. Production'ga hech narsa ketmaydi.
class FakeScreenPrivacy {
  FakeScreenPrivacy(this.tester) {
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, _handle);
    addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, null));
  }

  static const channel = MethodChannel('test/screen_privacy');

  final WidgetTester tester;

  /// `setSecure` qiymatlari ketma-ketligi.
  final calls = <bool>[];

  /// Yoqilganda native himoyani tasdiqlaydimi.
  bool secure = true;

  /// Javobdagi ekran yozuvi holati.
  bool captured = false;

  /// Berilsa — chaqiruv shu xatoni tashlaydi.
  Object? error;

  /// Berilsa — javob shu tugaguncha kechiktiriladi.
  Completer<void>? gate;

  /// Shu soxta kanal bilan yoqilgan himoya.
  Override get override =>
      screenPrivacyChannelProvider.overrideWithValue(ScreenPrivacyChannel(channel: channel, enabled: true));

  /// O'chirilgan himoya (testlardagi standart holat).
  static Override get disabled =>
      screenPrivacyChannelProvider.overrideWithValue(ScreenPrivacyChannel(channel: channel, enabled: false));

  Future<Object?> _handle(MethodCall call) async {
    if (call.method != 'setSecure') return null;
    final on = (call.arguments as Map)['on'] == true;
    calls.add(on);
    final wait = gate;
    if (wait != null) await wait.future;
    final e = error;
    if (e != null) throw e;
    return {'secure': on && secure, 'layer': true, 'captured': on && captured};
  }

  /// Native → Dart hodisasi (`captured`, `screenshot`, `secure`).
  Future<void> send(String method, [Map<String, Object?>? args]) async {
    final data = const StandardMethodCodec().encodeMethodCall(MethodCall(method, args));
    await tester.binding.defaultBinaryMessenger.handlePlatformMessage(channel.name, data, (_) {});
  }
}

/// Mikrotopshiriqlar va kanal javoblari yetib borsin.
Future<void> flushPrivacy(WidgetTester tester) async {
  for (var i = 0; i < 4; i++) {
    await tester.pump();
  }
}
