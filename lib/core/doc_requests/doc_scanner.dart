import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:flutter/services.dart';

/// Skaner natijasi: bitta PDF (vaqtinchalik papkada) va varaqlar soni.
class DocScanResult {
  const DocScanResult({required this.path, required this.pages});

  final String path;
  final int pages;
}

/// Skanerlangan (yoki galereyadan olingan) bitta varaq: tik JPEG vaqtinchalik
/// papkada (`scan_pages/<uuid>/page_NN.jpg`), o'lchami (piksel) va hajmi.
/// [original] — galereya suratidan hujjat chetlari topilib kesilgan bo'lsa,
/// kesilmagan nusxasi (iPhone; foydalanuvchi qaytara oladi).
/// [corners] — o'sha topilgan chetlar [original] da (2026-11-24, "Kesish"dagi
/// «Avto»): 0…1, chap yuqori boshlang'ich — chap yuqori, o'ng yuqori, o'ng
/// past, chap past (8 son); yo'q — null.
class DocScanPage {
  const DocScanPage({
    required this.path,
    required this.width,
    required this.height,
    required this.bytes,
    this.original,
    this.corners,
  });

  final String path;
  final int width;
  final int height;
  final int bytes;
  final DocScanPage? original;
  final List<double>? corners;

  /// Kanal javobidagi bitta varaq; yo'li bo'lmasa — null.
  static DocScanPage? fromMap(Object? raw, {bool nested = true}) {
    if (raw is! Map) return null;
    final path = raw['path'];
    if (path is! String || path.isEmpty) return null;
    int n(Object? v) => v is num ? v.toInt() : 0;
    return DocScanPage(
      path: path,
      width: n(raw['width']),
      height: n(raw['height']),
      bytes: n(raw['bytes']),
      original: nested ? fromMap(raw['original'], nested: false) : null,
      corners: nested ? _corners(raw['corners']) : null,
    );
  }

  /// 8 ta chekli son (0…1 ga qisiladi); boshqacha — null.
  static List<double>? _corners(Object? raw) {
    if (raw is! List || raw.length != 8) return null;
    final out = <double>[];
    for (final v in raw) {
      if (v is! num || !v.isFinite) return null;
      out.add(v.toDouble().clamp(0.0, 1.0));
    }
    return out;
  }
}

/// [DocScanner.scanPages] / [DocScanner.importImages] natijasi: varaqlar va
/// skanerda olinganlar soni ([total] > `pages.length` — chegaradan ortig'i
/// olinmadi).
class DocScanPages {
  const DocScanPages({required this.pages, required this.total});

  final List<DocScanPage> pages;
  final int total;

  /// Chegara tufayli olinmagan varaqlar.
  int get dropped => total > pages.length ? total - pages.length : 0;
}

/// Skaner xatosi: [code] — `busy` (allaqachon ochiq), `unavailable`,
/// `no_window`, `camera_denied` (kamera ruxsati berilmagan — iPhone),
/// `camera_restricted` (ota-ona nazorati), `network` (Android: skaner moduli
/// yuklanmadi), `scan`, `write`, `import`.
class DocScanException implements Exception {
  const DocScanException(this.code);

  final String code;

  /// Kameraga ruxsat yo'q (sozlamalardan yoqiladi yoki cheklangan).
  bool get camera => code == 'camera_denied' || code == 'camera_restricted';

  @override
  String toString() => 'DocScanException($code)';
}

/// Hujjat skaneri — kanal `tezkor/doc_scanner`:
/// iOS — VisionKit (`VNDocumentCameraViewController`, `DocScannerBridge.swift`),
/// Android — Google ML Kit Document Scanner (`DocScannerPlugin.kt`, Play
/// xizmatlari kerak). Chetlari o'zi topiladi va to'g'rilanadi. Simulyatorda,
/// kamerasiz qurilmada va Play xizmatlarisiz — mavjud emas (variant
/// ko'rsatilmaydi).
///
/// - `isAvailable` → bool (bir marta so'raladi, keyin eslab qolinadi);
/// - `scan {maxPages, quality}` → `{path, pages}` yoki null (bekor qilindi) —
///   ko'p varaqli skan bitta PDF ("Mijozdan hujjat so'rash");
/// - `scanPages {maxPages, quality, maxSide}` → `{pages: [...], total}` yoki
///   null — har varaq alohida JPEG ("Hujjatni skanerlash", ilova ko'rib
///   chiqib, o'zi PDF qiladi). Skaner yopilib, varaqlar yozila boshlaganda
///   native qism `captured {pages}` yuboradi ([scanPages] ning `onCaptured`);
/// - `importImages {paths, maxSide, quality, maxPages}` — galereya suratlari
///   varaq bo'ladi (faqat iPhone: Android'da ML Kit skanerining o'zida
///   galereya bor — [galleryImport]);
/// - `openSettings` — ilovaning tizim sozlamalari (kamera ruxsati).
///
/// Widget testlarida (`FLUTTER_TEST`) — mavjud emas va kanal chaqirilmaydi;
/// testlar [debugAvailable] yoki soxta kanal bilan almashtiradi.
class DocScanner {
  DocScanner({MethodChannel? channel, bool? testEnvironment, bool? ios})
    : _channel = channel ?? const MethodChannel('tezkor/doc_scanner'),
      _test = testEnvironment ?? Platform.environment.containsKey('FLUTTER_TEST'),
      _ios = ios ?? Platform.isIOS;

  static DocScanner instance = DocScanner();

  final MethodChannel _channel;
  final bool _test;
  final bool _ios;
  bool? _available;

  /// Hozir kutilayotgan `scanPages` ning "kamera yopildi" chaqiruvi.
  void Function(int pages, int total)? _onCaptured;
  bool _listening = false;

  /// Testlar uchun: mavjudlik javobi (null — odatdagidek).
  @visibleForTesting
  static bool? debugAvailable;

  /// Galereyadagi suratlarni ilovaning o'zi varaq qiladimi (iPhone). Android'da
  /// ML Kit skanerining o'zida galereya tugmasi bor — bu yerda false.
  bool get galleryImport => _ios;

  Future<bool> isAvailable() async {
    final forced = debugAvailable;
    if (forced != null) return forced;
    if (_test) return false;
    final cached = _available;
    if (cached != null) return cached;
    try {
      return _available = await _channel.invokeMethod<bool>('isAvailable') ?? false;
    } on PlatformException {
      return _available = false;
    } on MissingPluginException {
      return _available = false;
    }
  }

  /// Skanerni ochadi. null — foydalanuvchi bekor qildi. Xato — [DocScanException].
  Future<DocScanResult?> scan({int maxPages = 20, double quality = 0.7}) async {
    if (_test && debugAvailable == null) throw const DocScanException('unavailable');
    final r = await _invoke('scan', {'maxPages': maxPages, 'quality': quality});
    if (r == null) return null;
    final path = r['path'];
    if (path is! String || path.isEmpty) throw const DocScanException('write');
    final pages = r['pages'];
    return DocScanResult(path: path, pages: pages is int && pages > 0 ? pages : 1);
  }

  /// Skanerni varaqlar rejimida ochadi: har varaq — alohida JPEG. null — bekor
  /// qilindi (yoki birorta varaq olinmadi). [onCaptured] — kamera yopildi,
  /// varaqlar yozilmoqda (ko'rib chiqish sahifasini skelet bilan ochish uchun;
  /// natija biroz keyin keladi). Xato — [DocScanException].
  Future<DocScanPages?> scanPages({
    int maxPages = 30,
    double quality = 0.8,
    int maxSide = 2500,
    void Function(int pages, int total)? onCaptured,
  }) async {
    if (_test && debugAvailable == null) throw const DocScanException('unavailable');
    _listen();
    _onCaptured = onCaptured;
    try {
      final r = await _invoke('scanPages', {'maxPages': maxPages, 'quality': quality, 'maxSide': maxSide});
      if (r == null) return null;
      final out = _pagesOf(r, code: 'write');
      return out.pages.isEmpty ? null : out;
    } finally {
      if (identical(_onCaptured, onCaptured)) _onCaptured = null;
    }
  }

  /// Galereya suratlari ([paths], tartibi bilan) — varaqlar (iPhone): hujjat
  /// chetlari topilsa kesiladi va to'g'rilanadi. Android'da — `unavailable`.
  Future<DocScanPages> importImages(
    List<String> paths, {
    int maxPages = 30,
    double quality = 0.8,
    int maxSide = 2500,
  }) async {
    if (!_ios || (_test && debugAvailable == null)) throw const DocScanException('unavailable');
    final r = await _invoke('importImages', {
      'paths': paths,
      'maxPages': maxPages,
      'quality': quality,
      'maxSide': maxSide,
    });
    if (r == null) throw const DocScanException('import');
    final out = _pagesOf(r, code: 'import');
    if (out.pages.isEmpty) throw const DocScanException('import');
    return out;
  }

  /// Ilovaning tizim sozlamalari (kamera ruxsatini yoqish uchun). Ochilmasa — false.
  Future<bool> openSettings() async {
    if (_test) return false;
    try {
      return await _channel.invokeMethod<bool>('openSettings') ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  Future<Map<Object?, Object?>?> _invoke(String method, Map<String, Object?> args) async {
    try {
      return await _channel.invokeMapMethod<Object?, Object?>(method, args);
    } on PlatformException catch (e) {
      if (e.code == 'unavailable') _available = false;
      throw DocScanException(e.code);
    } on MissingPluginException {
      _available = false;
      throw const DocScanException('unavailable');
    }
  }

  static DocScanPages _pagesOf(Map<Object?, Object?> r, {required String code}) {
    final raw = r['pages'];
    if (raw is! List) throw DocScanException(code);
    final pages = [for (final p in raw) ?DocScanPage.fromMap(p)];
    final total = r['total'];
    return DocScanPages(pages: pages, total: total is int && total > pages.length ? total : pages.length);
  }

  /// Native qismdan keladigan `captured` chaqiruvini tinglaydi (bir marta).
  void _listen() {
    if (_listening) return;
    _listening = true;
    _channel.setMethodCallHandler((call) async {
      if (call.method != 'captured') return null;
      final args = call.arguments;
      int n(Object? v) => v is num ? v.toInt() : 0;
      final pages = args is Map ? n(args['pages']) : 0;
      final total = args is Map ? n(args['total']) : pages;
      if (pages > 0) _onCaptured?.call(pages, total < pages ? pages : total);
      return null;
    });
  }
}
