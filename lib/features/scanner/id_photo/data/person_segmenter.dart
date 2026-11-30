import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/services.dart';

import 'package:tezkor_himoya_app/features/scanner/capture/data/page_normalizer.dart';
import 'package:tezkor_himoya_app/features/scanner/id_photo/data/id_photo_render.dart' show IdPhotoException;

/// Tayyorlangan surat: tik JPEG ([imagePath], [width] × [height]), odam
/// niqobi ([maskPath] — PNG, alfa = odam; null — bu telefonda fon
/// almashtirilmaydi) va yuz qutisi ([face], piksellarda; null — topilmadi).
class PersonCutout {
  const PersonCutout({required this.imagePath, required this.width, required this.height, this.maskPath, this.face});

  final String imagePath;
  final int width;
  final int height;
  final String? maskPath;
  final Rect? face;

  bool get canReplaceBackground => maskPath != null;

  /// Kanal javobi (`segmentPerson`); noto'g'ri bo'lsa — null.
  static PersonCutout? fromMap(Object? raw) {
    if (raw is! Map) return null;
    final image = raw['image'];
    if (image is! String || image.isEmpty) return null;
    int n(Object? v) => v is num ? v.toInt() : 0;
    final w = n(raw['width']), h = n(raw['height']);
    if (w <= 0 || h <= 0) return null;
    final mask = raw['mask'];
    return PersonCutout(
      imagePath: image,
      width: w,
      height: h,
      maskPath: mask is String && mask.isNotEmpty ? mask : null,
      face: faceOf(raw['face'], w, h),
    );
  }

  /// `[x, y, w, h]` (0…1, chap yuqori boshlang'ich) → piksellardagi quti.
  static Rect? faceOf(Object? raw, int width, int height) {
    if (raw is! List || raw.length != 4) return null;
    final v = <double>[];
    for (final e in raw) {
      if (e is! num || !e.isFinite) return null;
      v.add(e.toDouble().clamp(0.0, 1.0));
    }
    if (v[2] <= 0 || v[3] <= 0) return null;
    return Rect.fromLTWH(v[0] * width, v[1] * height, v[2] * width, v[3] * height);
  }
}

/// Suratdagi odamni ajratish (fonni almashtirish uchun) — kanal
/// `tezkor/doc_scanner` → `segmentPerson {path, maxSide, outDir}`:
/// iPhone — Vision (`VNGeneratePersonSegmentationRequest` va yuz qutisi),
/// telefonning o'zida, internetsiz. Android'da yo'q — surat faqat
/// tayyorlanadi (EXIF, o'lcham), niqobsiz: kesish va o'lcham ishlaydi.
/// Surat va niqob ilovaning vaqtinchalik papkasida, hech qayerga
/// yuborilmaydi va log qilinmaydi.
class PersonSegmenter {
  PersonSegmenter({MethodChannel? channel, bool? ios, bool? testEnvironment})
    : _channel = channel ?? const MethodChannel('tezkor/doc_scanner'),
      _ios = ios ?? Platform.isIOS,
      _test = testEnvironment ?? Platform.environment.containsKey('FLUTTER_TEST');

  final MethodChannel _channel;
  final bool _ios;
  final bool _test;

  /// Tayyor surat uzun tomoni (piksel): 4×6 sm ham 300 dpi'da sig'adi.
  static const maxSide = 2000;

  /// [path] dagi suratni tayyorlaydi; natija [outDir] da. Xato — [IdPhotoException]
  /// (`read`, `no_person`).
  Future<PersonCutout> prepare(String path, {required String outDir}) async {
    if (_ios && !_test) {
      try {
        final r = await _channel.invokeMapMethod<Object?, Object?>('segmentPerson', {
          'path': path,
          'maxSide': maxSide,
          'outDir': outDir,
        });
        final cut = PersonCutout.fromMap(r);
        if (cut != null) return cut;
        throw const IdPhotoException('read');
      } on PlatformException catch (e) {
        if (e.code == 'no_person' || e.code == 'read') throw IdPhotoException(e.code);
        // `unavailable` va boshqalar — niqobsiz davom etamiz.
      } on MissingPluginException {
        // Niqobsiz davom etamiz.
      }
    }
    return plain(path, outDir: outDir);
  }

  /// Niqobsiz: surat EXIF va o'lcham bo'yicha tayyorlanadi.
  static Future<PersonCutout> plain(String path, {required String outDir}) async {
    try {
      final rnd = math.Random().nextInt(1 << 30).toRadixString(16);
      final page = await PageNormalizer.normalizeInBackground(
        path,
        outPath: '$outDir/photo_$rnd.jpg',
        maxSide: maxSide,
        quality: 92,
      );
      return PersonCutout(imagePath: page.path, width: page.width, height: page.height);
    } on PageNormalizeException {
      throw const IdPhotoException('read');
    }
  }
}
