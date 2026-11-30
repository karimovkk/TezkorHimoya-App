import 'dart:io' show Platform;

import 'package:flutter/services.dart';

/// Matnni o'qib bo'lmadi: `unavailable` (bu telefonda yo'q), `ocr` (o'qishda
/// xato), `read` (rasm ochilmadi).
class ScanTextException implements Exception {
  const ScanTextException(this.code);

  final String code;

  @override
  String toString() => 'ScanTextException($code)';
}

/// Sahifadagi matnni o'qish ("Matnni olish", CamScanner'dagi OCR) — iPhone'da
/// Apple Vision (`VNRecognizeTextRequest`, kanal `tezkor/doc_scanner` →
/// `recognizeText`), telefonning o'zida, internetsiz. Android'da yo'q (ML Kit
/// matn modeli — yangi bog'liqlik). Matn saqlanmaydi va log qilinmaydi.
/// Widget testlarida — mavjud emas, kanal chaqirilmaydi (soxtasi bilan).
class ScanTextReader {
  ScanTextReader({MethodChannel? channel, bool? ios, bool? testEnvironment})
    : _channel = channel ?? const MethodChannel('tezkor/doc_scanner'),
      _ios = ios ?? Platform.isIOS,
      _test = testEnvironment ?? Platform.environment.containsKey('FLUTTER_TEST');

  final MethodChannel _channel;
  final bool _ios;
  final bool _test;

  /// "Matn" tugmasi ko'rinadimi.
  bool get available => _ios && !_test;

  /// [path] dagi rasm matni; [turns] — sahifa ekranda soat yo'nalishida necha
  /// chorak burilgan (matn shu holatda o'qiladi). Matn bo'lmasa — bo'sh satr.
  Future<String> read(String path, {int turns = 0}) async {
    if (!available) throw const ScanTextException('unavailable');
    try {
      final r = await _channel.invokeMapMethod<Object?, Object?>('recognizeText', {'path': path, 'turns': turns % 4});
      final text = r?['text'];
      return text is String ? text.trim() : '';
    } on PlatformException catch (e) {
      throw ScanTextException(e.code);
    } on MissingPluginException {
      throw const ScanTextException('unavailable');
    }
  }
}
